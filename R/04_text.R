# 04_text.R
# What were people talking about? Hashtags and words, phase by phase.

source("R/00_packages.R")

hashtags <- read_csv("data/hashtags.csv", show_col_types = FALSE)
words    <- read_csv("data/words.csv", show_col_types = FALSE)

# 1. Top hashtags overall -----------------------------------------------------
top_hashtags <- hashtags |>
  group_by(hashtag) |>
  summarise(n = sum(n), .groups = "drop") |>
  slice_max(n, n = 15)

p_hash <- ggplot(top_hashtags, aes(n, fct_reorder(paste0("#", hashtag), n))) +
  geom_col(fill = pal[["original"]]) +
  labs(title = "Most used hashtags", x = "Uses", y = NULL)
ggsave("figures/06_top_hashtags.png", p_hash, width = 7, height = 5, dpi = 150)

# 2. Words that characterise each phase (TF-IDF) -------------------------------
# TF-IDF highlights words frequent in one phase but rare in the others,
# which is more informative than raw counts (always "gigafactory"...).
by_phase <- words |>
  group_by(phase, word) |>
  summarise(n = sum(n), .groups = "drop") |>
  bind_tf_idf(word, phase, n)

top_tfidf <- by_phase |>
  group_by(phase) |>
  slice_max(tf_idf, n = 10, with_ties = FALSE) |>
  ungroup()
write_csv(top_tfidf, "data/summary_words_by_phase.csv")

p_tfidf <- ggplot(top_tfidf, aes(tf_idf, reorder_within(word, tf_idf, phase), fill = phase)) +
  geom_col(show.legend = FALSE) +
  scale_y_reordered() +
  facet_wrap(~phase, scales = "free_y") +
  labs(title = "Words that define each phase (TF-IDF)",
       subtitle = "Original tweets, replies and quotes; retweets excluded",
       x = NULL, y = NULL) +
  theme(axis.text.x = element_blank())
ggsave("figures/07_words_by_phase.png", p_tfidf, width = 11, height = 4.5, dpi = 150)
