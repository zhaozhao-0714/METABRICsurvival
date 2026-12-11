.package_cache <- new.env(parent = emptyenv())

.extdata_path <- function(filename) {
  path <- system.file("extdata", filename, package = "METABRICsurvival")
  if (!nzchar(path) || !file.exists(path)) {
    stop("Packaged file is unavailable: ", filename, call. = FALSE)
  }
  path
}

.load_model <- function() {
  if (is.null(.package_cache$model)) {
    .package_cache$model <- readRDS(.extdata_path("final_model.rds"))
  }
  .package_cache$model
}

.load_metadata <- function() {
  if (is.null(.package_cache$metadata)) {
    .package_cache$metadata <- readRDS(.extdata_path("final_model_metadata.rds"))
  }
  .package_cache$metadata
}

#' Load the Bundled Example Patient Records
#'
#' Reads ten example METABRIC patient records containing all 680 model input
#' columns. These records provide a direct way to test the prediction functions.
#'
#' @return A data frame with 10 rows and 680 columns.
#' @export
#' @examples
#' example_data <- metabric_example_input()
#' dim(example_data)
metabric_example_input <- function() {
  utils::read.csv(
    .extdata_path("example_input.csv"),
    check.names = FALSE,
    na.strings = c("", "NA")
  )
}

#' Describe the Required Model Inputs
#'
#' Returns the feature name, biological or clinical type, expected data type,
#' whether the column is required, whether missing values are allowed, and the
#' accepted values for each input feature.
#'
#' @return A data frame describing all 680 required input columns.
#' @export
#' @examples
#' schema <- metabric_input_schema()
#' head(schema)
#' table(schema$Feature_type)
metabric_input_schema <- function() {
  utils::read.csv(
    .extdata_path("input_schema.csv"),
    stringsAsFactors = FALSE
  )
}

#' Return the Bundled Model Metadata
#'
#' Provides model settings, feature definitions, package versions, threshold
#' selection, cross-validation results, independent test-set performance,
#' bootstrap confidence intervals, calibration metrics and SHAP summaries.
#'
#' @return A named list containing the complete model metadata.
#' @export
#' @examples
#' metadata <- metabric_model_metadata()
#' metadata$Independent_test_performance[, c("AUROC", "AUPRC", "Accuracy")]
metabric_model_metadata <- function() {
  .load_metadata()
}
