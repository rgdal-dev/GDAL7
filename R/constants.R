# ============================================================================
# GDAL constants and capabilities
# ============================================================================

#' GDAL's integer constants
#'
#' The enumerators GDAL declares: data types (`GDT_*`), access modes (`GA_*`),
#' colour interpretations (`GCI_*`), resampling algorithms (`GRA_*`,
#' `GRIORA_*`), open flags (`OF_*`), error classes (`CE_*`, `CPLE_*`) and the
#' rest. They are returned as one named vector rather than exported one by one,
#' so that GDAL7 adds two names to the search path instead of two hundred.
#'
#' A constant that the GDAL in use is too old to declare is absent from the
#' vector. See [gdal7_capabilities()] for the same question about bindings.
#'
#' @param prefix Optional. Keep only the constants whose names start with this.
#' @return A named integer vector.
#' @examples
#' head(gdal_constants("GDT_"))
#' gdal_constants("GA_")
#' @export
gdal_constants <- function(prefix = NULL) {
  values <- GDAL7_integer_constants()
  if (is.null(prefix)) {
    return(values)
  }
  values[startsWith(names(values), prefix)]
}

#' GDAL's string constants
#'
#' The metadata and capability keys GDAL declares: driver metadata
#' (`DMD_*`), driver capabilities (`DCAP_*`), dataset capabilities (`GDsC*`)
#' and dimension types (`DIM_TYPE_*`). These are the keys to pass to
#' [get_metadata_item()] and [test_capability()].
#'
#' @param prefix Optional. Keep only the constants whose names start with this.
#' @return A named character vector.
#' @examples
#' head(gdal_string_constants("DCAP_"))
#' @export
gdal_string_constants <- function(prefix = NULL) {
  values <- GDAL7_string_constants()
  if (is.null(prefix)) {
    return(values)
  }
  values[startsWith(names(values), prefix)]
}

#' What this build of GDAL7 can reach
#'
#' Some bindings call GDAL functions that are newer than GDAL7's own minimum.
#' Those bindings always exist, so that loading the package never depends on
#' which GDAL it was built against, but calling one that the GDAL in use is too
#' old for raises an error naming the release it needs. This is how to ask
#' first.
#'
#' A binding not listed here needs nothing newer than GDAL7's minimum and is
#' always available.
#'
#' @return A data frame with one row per guarded binding: `binding`, the GDAL
#'   release it needs (`gdal`), and whether this build has it (`available`).
#' @examples
#' gdal7_capabilities()
#' @export
gdal7_capabilities <- function() {
  info <- GDAL7_capabilities()
  data.frame(
    binding = info$binding,
    gdal = info$gdal,
    available = info$available,
    stringsAsFactors = FALSE
  )
}

#' The GDAL library GDAL7 is running against
#'
#' @return A named character vector: the `release` name, its `date`, and the
#'   full `version` string GDAL reports.
#' @examples
#' gdal_release()
#' @export
gdal_release <- function() {
  info <- GDAL7_gdal_version()
  stats::setNames(info, c("release", "date", "version"))
}

#' Which GDAL this GDAL7 carries or uses
#'
#' **Discussion draft: names and contents may change.** GDAL7 can hold its own
#' copy of GDAL (vendored) or use one installed on the system (adaptive). This
#' reports which, by looking at the code that is loaded, together with what
#' another package would need to know to share it.
#'
#' With an adaptive build GDAL can be upgraded after GDAL7 was compiled. When
#' `gdal_build` and `gdal_runtime` differ, [gdal7_capabilities()] and the
#' `c_api_available` count still describe the build.
#'
#' @return A named list:
#'   * `mode`: `"vendored"`, `"adaptive"`, or `NA` if it cannot be told
#'   * `library`: the file GDAL's code was loaded from
#'   * `gdal_build`, `gdal_runtime`: GDAL's version when GDAL7 was compiled,
#'     and now
#'   * `proj_runtime`: PROJ's version now
#'   * `gdal_data`: the `GDAL_DATA` option, or `NA` if GDAL uses its default
#'   * `proj_data`: the folders PROJ searches
#'   * `drivers`: how many drivers are registered
#'   * `c_api_version`: the version of the C interface for other packages
#'   * `c_api_offered`, `c_api_available`: how many GDAL functions that
#'     interface covers, and how many of them this build provides
#' @examples
#' str(gdal7_config())
#' @export
gdal7_config <- function() {
  GDAL7_config()
}
