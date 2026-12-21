# Who amplified Verkor? A Twitter network analysis in R

How did the news of a French battery gigafactory spread on Twitter, and who carried it?
This project maps **3,434 tweets about Verkor (2020-2022)** as a network of accounts
retweeting, replying to and mentioning each other, a method also called *twittography*.

📄 **[Read the full report](https://labarth3.github.io/verkor-twitter-network-R/)**

![Network map](figures/05_network_map.png)

## Key findings

* **Event-driven conversation.** Almost all the activity happens around a few announcements.
  The busiest day by far is 2 February 2022, when the Dunkirk gigafactory was announced.
* **Politicians, not the company, carried the peak.** The most amplified account is the
  President of the Republic, ahead of Verkor itself, the Minister for Industry and the
  president of the Hauts-de-France region. This fits the **multi-step flow model**:
  information goes from the source to relays, then from relays to the public.
* **Separate audiences.** The network splits into political, regional, economic and
  business-media communities, linked by a few bridge accounts.

## Methods

| Step | What it does | Tools |
|------|--------------|-------|
| Data preparation | Builds a network of who retweets / replies to / mentions whom, anonymises private accounts | `dplyr`, `tidyr` |
| Timeline | Weekly volume, tweet types and engagement by phase | `ggplot2` |
| Network analysis | Centrality (PageRank, betweenness), community detection (Louvain), network map | `igraph`, `ggraph` |
| Text mining | Top hashtags, words specific to each phase (TF-IDF) | `tidytext` |
| Report | Reproducible HTML report | `rmarkdown` |

## Project structure

```
verkor-twitter-network-R/
├── R/
│   ├── 00_packages.R        # installs and loads packages
│   ├── 01_build_dataset.R   # raw tweets -> anonymised tables (needs raw data)
│   ├── 02_timeline.R        # when did people talk about Verkor?
│   ├── 03_network.R         # who amplified whom? (centrality, communities, map)
│   └── 04_text.R            # what did they talk about? (hashtags, TF-IDF)
├── data/                    # anonymised, aggregated tables (safe to share)
├── data-raw/                # raw tweets, NOT published (see its README)
├── figures/                 # charts produced by the scripts
├── report/report.Rmd        # the analysis written up
├── docs/index.html          # the rendered report (GitHub Pages)
└── run_all.R                # runs everything
```

## How to run it

1. Install [R](https://cran.r-project.org/) and [RStudio](https://posit.co/download/rstudio-desktop/).
2. Clone this repository and open `verkor-twitter-network-R.Rproj`.
3. Run `source("run_all.R")`.

Missing packages are installed automatically. The raw tweets are not included, so step 1
(`01_build_dataset.R`) is skipped and the scripts use the anonymised tables in `data/`.

## Data and privacy

* Tweets were collected via the Twitter API v2 during my Master's coursework
  (French tweets mentioning "Verkor").
* **No tweet text and no tweet ID is published.** Words are only shared as counts per
  month, keeping words used at least twice.
* **Private accounts are pseudonymised** (`user_0001`, ...) with a random mapping that is
  not saved. Only organisations (companies, media, public bodies, parties) and elected
  officials acting in their public role are shown by name. The full list is in
  [`data/public_accounts.csv`](data/public_accounts.csv).

## Limits

* Only French tweets containing "Verkor" were collected.
* Follower counts were not collected: "influence" here means amplification *within this
  conversation*, not overall reach.

## About

Project from my Master's in International Strategy and Competitive Intelligence
(Paris 1 Panthéon-Sorbonne), rewritten as a reproducible R project.
