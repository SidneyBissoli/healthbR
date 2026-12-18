# DATASUS writes the AMP files of the SIA with the values in the wrong columns,
# and healthbR puts them back (R/sia_layout.R). This reads the newest AMP file
# and fails when it no longer has the layout the repair expects: either DATASUS
# corrected the files or changed them again.

pkgload::load_all(quiet = TRUE)

months <- rev(seq(
  as.Date(format(Sys.Date(), "%Y-%m-01")),
  by = "-1 month",
  length.out = 12
))
newest <- NULL
for (i in rev(seq_along(months))) {
  newest <- tryCatch(
    withCallingHandlers(
      sia_data(
        year = as.integer(format(months[i], "%Y")),
        month = as.integer(format(months[i], "%m")),
        type = "AMP",
        uf = "MG",
        cache_dir = tempfile("sia")
      ),
      healthbR_unknown_layout = function(w) {
        stop(structure(
          class = c("layout_changed", "error", "condition"),
          list(message = conditionMessage(w), call = NULL)
        ))
      }
    ),
    layout_changed = function(e) e,
    error = function(e) {
      message(format(months[i], "%Y-%m"), ": ", conditionMessage(e))
      NULL
    }
  )
  if (!is.null(newest)) break
}

if (is.null(newest)) {
  stop("no AMP file of MG could be read in the last 12 months")
}
if (inherits(newest, "layout_changed")) {
  stop("AMP ", format(months[i], "%Y-%m"), ": ", conditionMessage(newest))
}
message(
  "AMP ", format(months[i], "%Y-%m"), ": ", nrow(newest),
  " records in the expected layout"
)
