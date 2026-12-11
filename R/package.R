#' METABRICsurvival: Reproducible METABRIC Survival Prediction
#'
#' An R interface to the XGBoost five-year all-cause survival classifier used
#' by the BIO215 capstone Shiny application. The package bundles the fitted
#' model, its preprocessing metadata, example patient records and performance
#' summaries.
#'
#' @section Main functions:
#' * [predict_survival()] returns `Death` or `Survived` for each patient.
#' * [predict_survival_details()] returns both class probabilities and the
#'   predicted class.
#' * [metabric_example_input()] loads ten example patient records.
#' * [metabric_input_schema()] describes all 680 required input columns.
#' * [metabric_model_metadata()] returns training, evaluation and
#'   interpretation metadata.
#'
#' @section Intended use:
#' This package is for education and research only. It has not been externally
#' validated and must not be used for clinical diagnosis or treatment decisions.
#'
#' @keywords internal
"_PACKAGE"

#' @importFrom janitor make_clean_names
#' @importFrom stats predict
#' @importFrom utils read.csv
#' @import workflows
#' @import parsnip
#' @import recipes
#' @import xgboost
NULL
