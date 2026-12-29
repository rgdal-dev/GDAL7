test_that("the configuration describes the GDAL that is loaded", {
  config <- gdal7_config()

  expect_true(config$mode %in% c("vendored", "adaptive", NA))
  expect_identical(config$gdal_runtime, gdal_release()[["release"]])
  expect_identical(config$drivers, gdal_get_driver_count())
  expect_match(config$proj_runtime, "^[0-9]+\\.[0-9]+\\.[0-9]+$")

  # The whole of GDAL lives in one file: GDAL7's own, or a library's.
  if (!is.na(config$mode)) {
    own <- grepl("^GDAL7\\.(so|dll|dylib)$", basename(config$library))
    expect_identical(config$mode == "vendored", own)
  }
})

test_that("the C interface offers what this GDAL provides", {
  config <- gdal7_config()

  expect_gt(config$c_api_available, 1000)
  expect_lte(config$c_api_available, config$c_api_offered)
})
