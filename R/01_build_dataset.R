# 01_build_dataset.R
# -----------------------------------------------------------------------------
# Turns the raw tweet collection (NOT shared, see data-raw/README.md) into
# small, anonymised tables saved in data/. Every other script only uses data/.
#
# Privacy rules applied here:
#   * Tweet texts and tweet IDs are never written to data/.
#   * Accounts of private individuals are replaced by random pseudonyms
#     ("user_0001", ...). The mapping is not saved, so it cannot be reversed.
#   * Real handles are kept only for organisations (media, companies,
#     public bodies, parties) and elected officials acting in their public role.
#     They are listed explicitly in `public_accounts` below.
#   * Word counts are aggregated by month and only words used at least twice
#     are kept, so individual tweets cannot be rebuilt.
# -----------------------------------------------------------------------------

source("R/00_packages.R")

raw_file <- "data-raw/verkorTotal.Rdata"
if (!file.exists(raw_file)) {
  stop("Raw data not found: ", raw_file,
       "\nThe published repository already contains the processed data in data/,",
       "\nso you can skip this script and run 02_timeline.R directly.")
}
load(raw_file) # creates `verkorTotal`
raw <- verkorTotal

# 1. Public accounts that are allowed to appear by name ------------------------
public_accounts <- tribble(
  ~handle,            ~category,
  "VerkorSA",         "Company",
  "renault_fr",       "Company",
  "renaultgroup",     "Company",
  "SchneiderElec",    "Company",
  "SchneiderElecFR",  "Company",
  "groupeidec",       "Company",
  "envisioncn",       "Company",
  "InnoEnergyFR",     "Investor / public funding",
  "InnoEnergyEU",     "Investor / public funding",
  "Bpifrance",        "Investor / public funding",
  "businessfrance",   "Public body",
  "hautsdefrance",    "Public body",
  "auvergnerhalpes",  "Public body",
  "DunkerquePort",    "Public body",
  "_Gravelines",      "Public body",
  "EmmanuelMacron",   "Elected official",
  "AgnesRunacher",    "Elected official",
  "xavierbertrand",   "Elected official",
  "P_Vergriete",      "Elected official",
  "EricPiolle",       "Elected official",
  "FDhersin",         "Elected official",
  "BertrandRingot",   "Elected official",
  "EcoloNord",        "Political party",
  "EcologistesHDF",   "Political party",
  "eelvNPdC",         "Political party",
  "LesEchos",         "Media",
  "LesEchosWeekEnd",  "Media",
  "LaTribune",        "Media",
  "LaTribuneAURA",    "Media",
  "LaTribuneTlse",    "Media",
  "lemondefr",        "Media",
  "lemondelenergie",  "Media",
  "bfmbusiness",      "Media",
  "lavoixdunord",     "Media",
  "VDNDunkerque",     "Media",
  "usinenouvelle",    "Media",
  "IndustrieTechno",  "Media",
  "bymaddyness",      "Media",
  "GreenUnivers",     "Media",
  "Actuenviro",       "Media",
  "PresencesMag",     "Media",
  "FlashTweet",       "Media",
  "goodmorning_biz",  "Media"
)

# 2. Who is who: Twitter user id -> handle ----------------------------------
# Handles are only known for accounts that were mentioned at least once.
mentions_long <- raw |>
  mutate(row = row_number()) |>
  select(row, author_id) |>
  mutate(m = raw$entities$mentions) |>
  filter(!vapply(m, is.null, logical(1))) |>
  unnest(m) |>
  select(row, author_id, start, username, mentioned_id = id)

id_to_handle <- mentions_long |>
  distinct(user_id = mentioned_id, handle = username)

all_ids <- unique(c(raw$author_id, mentions_long$mentioned_id,
                    na.omit(raw$in_reply_to_user_id)))

set.seed(2022) # reproducible order, but the mapping itself is never saved
users <- tibble(user_id = sample(all_ids)) |>
  left_join(id_to_handle |> distinct(user_id, .keep_all = TRUE), by = "user_id") |>
  mutate(is_public = handle %in% public_accounts$handle,
         pseudo    = sprintf("user_%04d", cumsum(!is_public)),
         label     = if_else(is_public, handle, pseudo)) |>
  left_join(public_accounts, by = "handle") |>
  mutate(category = coalesce(category, "Other accounts (anonymised)"))

label_of <- function(ids) users$label[match(ids, users$user_id)]

# 3. One row per tweet (no text, no id) ---------------------------------------
tweet_type <- vapply(raw$referenced_tweets, function(x) {
  if (is.null(x)) return("original")
  if ("retweeted" %in% x$type) return("retweet")
  if ("quoted" %in% x$type) return("quote")
  "reply"
}, character(1))

tweets <- tibble(
  tweet_key     = seq_len(nrow(raw)),
  created_at    = as.POSIXct(raw$created_at, format = "%Y-%m-%dT%H:%M:%OSZ", tz = "UTC"),
  type          = tweet_type,
  author        = label_of(raw$author_id),
  retweet_count = raw$public_metrics$retweet_count,
  reply_count   = raw$public_metrics$reply_count,
  like_count    = raw$public_metrics$like_count,
  quote_count   = raw$public_metrics$quote_count,
  n_hashtags    = vapply(raw$entities$hashtags, function(x) if (is.null(x)) 0L else nrow(x), integer(1)),
  n_mentions    = vapply(raw$entities$mentions, function(x) if (is.null(x)) 0L else nrow(x), integer(1)),
  has_link      = !vapply(raw$entities$urls, is.null, logical(1))
) |>
  mutate(date  = as.Date(created_at),
         month = format(created_at, "%Y-%m"),
         phase = case_when(
           date <  as.Date("2022-02-01") ~ "1. Before Dunkirk (2020-2021)",
           date <  as.Date("2022-03-01") ~ "2. Dunkirk announcement (Feb 2022)",
           TRUE                          ~ "3. After (Mar-Nov 2022)"
         )) |>
  select(tweet_key, date, month, phase, type, author, everything(), -created_at)

# 4. Interaction edges: who retweets / replies to / mentions whom -------------
#   * retweet : the retweeter -> the retweeted account ("RT @x:" is the
#               mention at position 3). Other mentions inside a retweet were
#               written by the original author, so they are ignored.
#   * reply   : the replier -> the account being answered
#   * mention : the author -> every other account cited in their own tweet
mentions_long <- mentions_long |>
  mutate(type = tweet_type[row],
         in_reply_to = raw$in_reply_to_user_id[row])

edges <- bind_rows(
  mentions_long |>
    filter(type == "retweet", start == 3) |>
    transmute(row, from = author_id, to = mentioned_id, edge_type = "retweet"),
  tibble(row = seq_len(nrow(raw)), from = raw$author_id, to = raw$in_reply_to_user_id) |>
    filter(!is.na(to)) |>
    mutate(edge_type = "reply"),
  mentions_long |>
    filter(type != "retweet", is.na(in_reply_to) | mentioned_id != in_reply_to) |>
    transmute(row, from = author_id, to = mentioned_id, edge_type = "mention")
) |>
  filter(from != to) |>
  mutate(date = tweets$date[row], phase = tweets$phase[row],
         from = label_of(from), to = label_of(to)) |>
  select(from, to, edge_type, date, phase)

# 5. Accounts table (labels and categories only) ------------------------------
accounts <- users |>
  filter(label %in% c(edges$from, edges$to, tweets$author)) |>
  select(account = label, category)

# 6. Hashtags and words, aggregated by month ----------------------------------
hashtags <- tibble(month = tweets$month, h = raw$entities$hashtags) |>
  filter(!vapply(h, is.null, logical(1))) |>
  unnest(h) |>
  count(month, hashtag = str_to_lower(tag), name = "n")

stop_fr <- c(stopwords::stopwords("fr", source = "stopwords-iso"),
             stopwords::stopwords("en"),
             "verkor", "amp", "rt", "via", "a", "c'est", "d'un", "d'une", "qu'il", "j'ai")

# Retweets are copies, so words are counted on original tweets, replies, quotes
words <- tibble(month = tweets$month, phase = tweets$phase,
                type = tweets$type, text = raw$text) |>
  filter(type != "retweet") |>
  mutate(text = str_replace_all(text, "\u2019", "'"),               # curly apostrophe
         text = str_remove_all(text, "https?://\\S+|@\\w+|#\\w+")) |>
  unnest_tokens(word, text, token = "words") |>
  mutate(word = str_remove(word, "^(l|d|j|qu|n|s|c|m)'")) |>
  filter(!word %in% stop_fr, !str_detect(word, "[0-9]"), nchar(word) > 2) |>
  count(month, phase, word, name = "n") |>
  group_by(word) |>
  filter(sum(n) >= 2) |>
  ungroup()

# 7. Save ---------------------------------------------------------------------
write_csv(tweets,          "data/tweets.csv")
write_csv(edges,           "data/edges.csv")
write_csv(accounts,        "data/accounts.csv")
write_csv(hashtags,        "data/hashtags.csv")
write_csv(words,           "data/words.csv")
write_csv(public_accounts, "data/public_accounts.csv")

cat("Tweets:", nrow(tweets), "| Edges:", nrow(edges),
    "| Accounts:", nrow(accounts),
    "| Named public accounts:", sum(accounts$category != "Other accounts (anonymised)"), "\n")
