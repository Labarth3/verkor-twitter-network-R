# Raw data (not published)

The original collection is a set of 3,434 French tweets mentioning Verkor
(July 2020 - November 2022), retrieved with the Twitter API v2 and saved as
`verkorTotal.Rdata`.

It is **not** included in this repository because:

* it contains the text and identifiers of tweets written by private individuals;
* X/Twitter's terms do not allow redistributing full tweet content.

`R/01_build_dataset.R` turns it into the anonymised tables in `data/`.
Those tables are enough to run every other script and rebuild the report.
