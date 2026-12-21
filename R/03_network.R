# 03_network.R
# "Twittography": map who amplifies whom in the Verkor conversation.
#
# Each account is a node. An arrow A -> B means A retweeted, replied to or
# mentioned B. Arrows are weighted by how many times it happened.

source("R/00_packages.R")

edges    <- read_csv("data/edges.csv", show_col_types = FALSE)
accounts <- read_csv("data/accounts.csv", show_col_types = FALSE)

# 1. Build the graph ----------------------------------------------------------
edge_weights <- edges |>
  count(from, to, name = "weight")

g <- graph_from_data_frame(edge_weights, directed = TRUE,
                           vertices = accounts |> filter(account %in% c(edges$from, edges$to)))

cat("Accounts in the network:", vcount(g), "\n")
cat("Links between accounts :", ecount(g), "\n")
cat("Density                :", signif(edge_density(g), 2), "\n")

# 2. Who is at the centre? ----------------------------------------------------
#   in_strength : how often the account was retweeted / mentioned / answered
#   out_strength: how often the account itself retweeted / mentioned others
#   pagerank    : importance, giving more weight to links from important accounts
#   betweenness : how often the account sits on the shortest path between two
#                 others, i.e. a "bridge" or relay between groups
centrality <- tibble(
  account      = V(g)$name,
  category     = V(g)$category,
  in_strength  = strength(g, mode = "in"),
  out_strength = strength(g, mode = "out"),
  pagerank     = page_rank(g)$vector,
  betweenness  = betweenness(g, directed = FALSE, weights = NA)
) |>
  arrange(desc(pagerank))

write_csv(centrality, "data/summary_centrality.csv")
print(head(centrality, 15))

top_influencers <- centrality |> slice_max(in_strength, n = 15)
p_top <- ggplot(top_influencers,
                aes(in_strength, fct_reorder(account, in_strength), fill = category)) +
  geom_col() +
  labs(title = "Most amplified accounts",
       subtitle = "Number of times each account was retweeted, mentioned or replied to",
       x = "Times amplified", y = NULL, fill = NULL) +
  theme(legend.position = "bottom")
ggsave("figures/03_most_amplified_accounts.png", p_top, width = 8, height = 5.5, dpi = 150)

# 3. Who amplifies which kind of account? ------------------------------------
by_category <- edges |>
  left_join(accounts, by = c("to" = "account")) |>
  count(phase, category) |>
  group_by(phase) |>
  mutate(share = n / sum(n)) |>
  ungroup()
write_csv(by_category, "data/summary_target_category_by_phase.csv")

p_cat <- ggplot(by_category, aes(share, fct_rev(phase), fill = category)) +
  geom_col() +
  scale_x_continuous(labels = percent) +
  labs(title = "Who gets amplified, by phase",
       subtitle = "Share of retweets, replies and mentions pointing to each kind of account",
       x = NULL, y = NULL, fill = NULL) +
  theme(legend.position = "bottom") +
  guides(fill = guide_legend(nrow = 2))
ggsave("figures/04_amplified_category_by_phase.png", p_cat, width = 9, height = 4, dpi = 150)

# 4. Communities --------------------------------------------------------------
# Louvain finds groups of accounts that interact more with each other than
# with the rest. It works on undirected graphs, so arrows are dropped here.
g_und <- as_undirected(g, mode = "collapse", edge.attr.comb = list(weight = "sum"))
set.seed(42)
comm <- cluster_louvain(g_und)
V(g)$community <- membership(comm)
cat("Communities found:", length(comm), "| modularity:", round(modularity(comm), 2), "\n")

# Describe each large community by its most central named accounts
communities <- tibble(account = V(g)$name, category = V(g)$category,
                      community = V(g)$community,
                      in_strength = strength(g, mode = "in")) |>
  group_by(community) |>
  summarise(size = n(),
            main_accounts = paste(head(account[order(-in_strength)], 4), collapse = ", "),
            .groups = "drop") |>
  arrange(desc(size))
write_csv(communities, "data/summary_communities.csv")
print(head(communities, 8))

# 5. Network map --------------------------------------------------------------
# Keep the largest connected group, and only accounts with at least 2 links,
# otherwise the picture is an unreadable hairball.
V(g)$amplified <- strength(g, mode = "in") # computed on the FULL network
comp <- components(g, mode = "weak")
core <- induced_subgraph(g, comp$membership == which.max(comp$csize))
core <- induced_subgraph(core, degree(core) >= 2)

# Name the 6 biggest communities after their most amplified account
top_communities <- head(communities, 6) |>
  mutate(name = paste0("Around ", sub(",.*", "", main_accounts)))
V(core)$group <- coalesce(top_communities$name[match(V(core)$community, top_communities$community)],
                          "Other communities")
V(core)$size  <- V(core)$amplified
V(core)$show  <- V(core)$category != "Other accounts (anonymised)" & V(core)$size >= 10

set.seed(1)
p_net <- ggraph(core, layout = "fr") +
  geom_edge_link(aes(alpha = weight), colour = "grey60", show.legend = FALSE) +
  geom_node_point(aes(size = size, colour = group), alpha = 0.85) +
  geom_node_text(aes(label = ifelse(show, name, "")), repel = TRUE, size = 3,
                 max.overlaps = Inf, bg.colour = "white") +
  scale_size_continuous(range = c(0.5, 12), guide = "none") +
  scale_colour_manual(values = c(setNames(c("#1f77b4", "#ff7f0e", "#2ca02c", "#d62728",
                                            "#9467bd", "#8c564b"), top_communities$name),
                                 "Other communities" = "grey75")) +
  labs(title = "The Verkor conversation on Twitter (2020-2022)",
       subtitle = paste("Node size = times amplified. Accounts with a single interaction are hidden.",
                        "Only public organisations and officials are named.", sep = "\n"),
       colour = NULL) +
  theme_void() +
  theme(legend.position = "bottom") +
  guides(colour = guide_legend(nrow = 2, override.aes = list(size = 4)))
ggsave("figures/05_network_map.png", p_net, width = 10, height = 9, dpi = 150, bg = "white")
