# 02_timeline.R
# When did people talk about Verkor, and how (original tweets vs retweets)?

source("R/00_packages.R")

tweets <- read_csv("data/tweets.csv", show_col_types = FALSE)

# Tweets per week, by type ----------------------------------------------------
weekly <- tweets |>
  mutate(week = as.Date(cut(date, "week"))) |>
  count(week, type)

p_weekly <- ggplot(weekly, aes(week, n, fill = type)) +
  geom_col(width = 6) +
  scale_fill_manual(values = pal) +
  scale_x_date(date_breaks = "3 months", date_labels = "%b %Y") +
  labs(title = "Tweets mentioning Verkor, per week",
       subtitle = "The February 2022 peak is the Dunkirk gigafactory announcement",
       x = NULL, y = "Tweets", fill = "Tweet type") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
ggsave("figures/01_tweets_per_week.png", p_weekly, width = 9, height = 4.5, dpi = 150)

# Busiest days ----------------------------------------------------------------
busiest_days <- tweets |> count(date, sort = TRUE) |> head(10)
print(busiest_days)

# Share of each tweet type by phase -------------------------------------------
type_by_phase <- tweets |>
  count(phase, type) |>
  group_by(phase) |>
  mutate(share = n / sum(n)) |>
  ungroup()

p_types <- ggplot(type_by_phase, aes(share, fct_rev(phase), fill = type)) +
  geom_col() +
  scale_fill_manual(values = pal) +
  scale_x_continuous(labels = percent) +
  labs(title = "How people talked about Verkor in each phase",
       subtitle = "During the announcement, most activity was people retweeting others",
       x = "Share of tweets", y = NULL, fill = "Tweet type")
ggsave("figures/02_tweet_types_by_phase.png", p_types, width = 9, height = 3.5, dpi = 150)

# Engagement of original content ----------------------------------------------
# Retweets carry the counters of the tweet they copy, so we only look at
# original tweets, quotes and replies here.
engagement <- tweets |>
  filter(type != "retweet") |>
  group_by(phase) |>
  summarise(tweets           = n(),
            median_likes     = median(like_count),
            mean_likes       = round(mean(like_count), 1),
            share_with_link  = percent(mean(has_link), accuracy = 1),
            .groups = "drop")
print(engagement)
write_csv(engagement, "data/summary_engagement_by_phase.csv")
