# data-raw/refresh_c_api.R
#
# Choose the GDAL C functions that GDAL7 offers to other packages, and record
# the release each first appeared in. Discussion draft: see
# inst/design/c-interface.md.
#
#   Rscript data-raw/refresh_c_api.R
#
# A function is included when GDAL's public headers declare it and GDAL's own
# SWIG interface files name it, or when EXTRA below lists it. The result is
# data-raw/gdal-c-api.csv, which data-raw/generate_c_api.R reads. Like
# refresh_symbol_versions.R this needs network access; generating does not.

TAGS <- c("v3.10.0", "v3.11.0", "v3.12.0", "v3.13.0")
LATEST <- TAGS[length(TAGS)]

HEADERS <- c(
  "port/cpl_conv.h", "port/cpl_error.h", "port/cpl_string.h", "port/cpl_vsi.h",
  "gcore/gdal.h", "gcore/gdalalgorithm.h", "gcore/gdalalgorithm_c.h",
  "alg/gdal_alg.h", "alg/gdalwarper.h", "apps/gdal_utils.h",
  "ogr/ogr_api.h", "ogr/ogr_srs_api.h"
)

SWIG_FILES <- c(
  "Algorithm.i", "Band.i", "ColorTable.i", "Dataset.i", "Dataset_import.i",
  "Driver.i", "MajorObject.i", "MultiDimensional.i", "Operations.i",
  "RasterAttributeTable.i", "Relationship.i", "SubdatasetInfo.i",
  "Transform.i", "XMLNode.i", "cpl.i", "gdal.i", "gdal_typemaps.i",
  "gdalconst.i", "ogr.i", "osr.i"
)

# Used by sf, gdalraster, vapour or GDAL7, but not named in the .i files:
# release functions, option parsing and warp set-up.
EXTRA <- c(
  "CSLFetchBoolean", "CSLTokenizeString2", "GDALBuildOverviews",
  "GDALCreateGenImgProjTransformer", "GDALDestroyGenImgProjTransformer",
  "GDALRasterizeGeometries", "GDALWarpAppOptionsSetQuiet",
  "GDALReleaseDataset", "GDALReleaseDimensions", "GDALReleaseAttributes",
  "OSRDestroySpatialReference", "OCTTransformEx", "GDALDatasetRasterIO",
  "GDALRasterIO", "GDALOpenEx", "GDALReferenceDataset", "GDALGetAccess",
  "GDALCreateWarpOptions", "GDALDestroyWarpOptions", "VSIFReadL"
)

# Tear GDAL down for the whole process. GDAL7 shares one GDAL between packages,
# so none of them may call these.
NEVER <- c("GDALDestroy", "GDALDestroyDriverManager", "OGRCleanupAll",
           "OSRCleanup", "CPLCleanupTLS", "CPLFinalizeTLS", "VSICleanupFileManager")

fetch <- function(tag, path) {
  url <- sprintf("https://raw.githubusercontent.com/OSGeo/gdal/%s/%s", tag, path)
  tryCatch(
    suppressWarnings(paste(readLines(url, warn = FALSE), collapse = "\n")),
    error = function(e) {
      if (grepl("cannot open", conditionMessage(e))) "" else stop(e)
    })
}

# Both kinds in one pass: GDAL has line comments that contain "/*", and taking
# block comments first would swallow the code that follows one.
strip_comments <- function(text) {
  gsub("(?s)/\\*.*?\\*/|//[^\n]*", " ", text, perl = TRUE)
}

# The functions one header exports. Variadic and deprecated ones are left out:
# the first cannot be forwarded, and the second should gain no new callers.
exported_functions <- function(text) {
  text <- strip_comments(text)
  text <- gsub("(?m)^[ \t]*#(?:.*\\\\\n)*.*$", "", text, perl = TRUE)
  text <- gsub("extern\\s+\"C\"\\s*\\{", "", text, perl = TRUE)
  text <- gsub("\\s+", " ", text, perl = TRUE)
  decls <- strsplit(text, ";", fixed = TRUE)[[1]]
  decls <- decls[grepl("\\bCPL_DLL\\b", decls, perl = TRUE)]
  decls <- decls[!grepl("\\.\\.\\.|CPL_WARN_DEPRECATED|\\btypedef\\b|\\{", decls, perl = TRUE)]
  pattern <- "^.*?\\bCPL_DLL\\b.*?\\b((?:GDAL|OGR_|OSR|OCT|CPL|VSI|CSL|OGR)\\w*) ?\\(.*$"
  decls <- decls[grepl(pattern, decls, perl = TRUE)]
  unique(sub(pattern, "\\1", decls, perl = TRUE))
}

message("Reading headers at ", paste(TAGS, collapse = ", "))
by_tag <- lapply(TAGS, function(tag) {
  found <- lapply(HEADERS, function(path) exported_functions(fetch(tag, path)))
  unique(unlist(found))
})
if (any(lengths(by_tag) < 500)) {
  stop("A tag gave too few functions; a download probably failed: ",
       paste(TAGS, lengths(by_tag), collapse = ", "))
}

swig <- lapply(file.path("swig/include", SWIG_FILES), fetch, tag = LATEST)
if (any(!nzchar(unlist(swig)))) stop("Missing SWIG file: ", SWIG_FILES[!nzchar(unlist(swig))][1])
swig <- strip_comments(paste(unlist(swig), collapse = "\n"))
words <- unique(regmatches(swig, gregexpr("\\w+", swig, perl = TRUE))[[1]])

latest <- by_tag[[length(TAGS)]]
# Guard against the parser quietly losing declarations.
probe <- c("GDALOpen", "GDALVersionInfo", "GDALGetDriverByName", "OGR_L_GetArrowStream")
if (!all(probe %in% latest & probe %in% words)) stop("The header or SWIG parse lost functions")
missing_extra <- setdiff(EXTRA, latest)
if (length(missing_extra)) stop("Not in GDAL: ", paste(missing_extra, collapse = ", "))

keep <- setdiff(latest[latest %in% c(words, EXTRA)], NEVER)
present <- vapply(by_tag, function(x) keep %in% x, logical(length(keep)))

# A function that disappears and comes back cannot be described by "since".
first <- max.col(present, ties.method = "first")
gaps <- vapply(seq_along(keep), function(i) !all(present[i, first[i]:length(TAGS)]), NA)
if (any(gaps)) stop("Not continuously present: ", paste(keep[gaps], collapse = ", "))

table <- data.frame(symbol = keep, since = sub("^v", "", TAGS)[first])
table <- table[order(table$symbol, method = "radix"), ]
utils::write.csv(table, "data-raw/gdal-c-api.csv", row.names = FALSE, quote = FALSE)
message(nrow(table), " functions written; ", length(latest), " exported by ", LATEST)
print(table(table$since))
