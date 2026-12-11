safe_dummy_names <- function(var, lvl, ordinal = FALSE) {
  lvl <- gsub("+", "_positive", lvl, fixed = TRUE)
  lvl <- gsub("-", "_negative", lvl, fixed = TRUE)
  make.names(paste0(var, "_", lvl), unique = TRUE)
}

prepare_survival_input <- function(newdata, metadata) {
  if (!is.data.frame(newdata)) {
    stop("Input must be a data.frame.", call. = FALSE)
  }

  if (nrow(newdata) == 0L) {
    stop("Input must contain at least one patient.", call. = FALSE)
  }

  newdata <- as.data.frame(newdata, stringsAsFactors = FALSE)
  names(newdata) <- janitor::make_clean_names(names(newdata), allow_dupes = TRUE)

  if (anyDuplicated(names(newdata)) > 0L) {
    stop("Duplicate column names detected.", call. = FALSE)
  }

  required_inputs <- metadata$Raw_inputs
  missing_columns <- setdiff(required_inputs, names(newdata))

  if (length(missing_columns) > 0L) {
    stop(
      "Missing required input columns: ",
      paste(missing_columns, collapse = ", "),
      call. = FALSE
    )
  }

  prepared <- newdata[, required_inputs, drop = FALSE]
  engineering <- metadata$Engineering_metadata

  for (feature in metadata$Numeric_inputs) {
    original <- trimws(as.character(prepared[[feature]]))
    original[!is.na(original) & original %in% c("", "NA")] <- NA_character_
    converted <- suppressWarnings(as.numeric(original))
    invalid <- !is.na(original) & is.na(converted)

    if (any(invalid)) {
      stop("Invalid numerical values in: ", feature, call. = FALSE)
    }

    if (any(is.infinite(converted))) {
      stop("Infinite numerical values in: ", feature, call. = FALSE)
    }

    prepared[[feature]] <- converted
  }

  if (anyNA(prepared[metadata$Expression_inputs])) {
    stop(
      "Missing gene expression values detected. ",
      "Please provide complete expression profiles.",
      call. = FALSE
    )
  }

  for (feature in metadata$Categorical_inputs) {
    values <- trimws(as.character(prepared[[feature]]))
    values[!is.na(values) & values %in% c("", "NA")] <- NA_character_
    prepared[[feature]] <- values
  }

  her2_values <- prepared$her2_status_measured_by_snp6
  her2_values[!is.na(her2_values) & her2_values == "UNDEF"] <- NA_character_
  prepared$her2_status_measured_by_snp6 <- her2_values

  for (feature in metadata$Categorical_inputs) {
    observed <- unique(prepared[[feature]][!is.na(prepared[[feature]])])
    invalid <- setdiff(observed, metadata$Categorical_levels[[feature]])

    if (length(invalid) > 0L) {
      stop(
        "Unsupported categorical values in ",
        feature,
        ": ",
        paste(invalid, collapse = ", "),
        call. = FALSE
      )
    }
  }

  for (feature in metadata$Mutation_variables) {
    mutation_value <- trimws(as.character(prepared[[feature]]))

    if (anyNA(mutation_value) || any(mutation_value %in% c("", "NA"))) {
      stop("Missing mutation information in: ", feature, call. = FALSE)
    }

    valid_annotation <- grepl("[A-Za-z]", mutation_value) & grepl("[0-9]", mutation_value)
    valid_mutation <- mutation_value %in% c("0", "1") | valid_annotation

    if (any(!valid_mutation)) {
      stop("Invalid mutation annotations in: ", feature, call. = FALSE)
    }

    prepared[[feature]] <- as.integer(mutation_value != "0")
  }

  prepared$tumor_node_interaction <- prepared$tumor_size *
    prepared$lymph_nodes_examined_positive

  prepared$triple_negative_status <- as.integer(
    prepared$er_status == "Negative" &
      prepared$pr_status == "Negative" &
      prepared$her2_status == "Negative"
  )

  prepared$hormone_receptor_positive <- as.integer(
    prepared$er_status == "Positive" | prepared$pr_status == "Positive"
  )

  prepared$cell_cycle_expression_score <- rowMeans(
    prepared[, engineering$cell_cycle_genes, drop = FALSE]
  )

  prepared$dna_repair_expression_score <- rowMeans(
    prepared[, engineering$dna_repair_expression_genes, drop = FALSE]
  )

  prepared$recorded_mutation_burden <- rowSums(
    prepared[, engineering$mutation_vars, drop = FALSE]
  )

  prepared$dna_repair_mutation_burden <- rowSums(
    prepared[, engineering$dna_repair_mutation_genes, drop = FALSE]
  )

  prepared$pi3k_mutation_burden <- rowSums(
    prepared[, engineering$pi3k_mutation_genes, drop = FALSE]
  )

  prepared[, metadata$Candidate_features, drop = FALSE]
}

#' Predict METABRIC Five-Year Survival Classes
#'
#' Applies the bundled XGBoost workflow to clinical, gene expression and
#' mutation features and returns the same classified outcome as the BIO215
#' Shiny application. A patient is classified as `Death` when the predicted
#' death probability is greater than or equal to the bundled threshold of
#' 0.222, and as `Survived` otherwise.
#'
#' @details
#' The input must contain all 680 columns returned by
#' [metabric_input_schema()]. Extra columns are ignored. Column names are
#' cleaned with [janitor::make_clean_names()] before matching. Gene expression
#' and mutation fields must be complete; allowed missing clinical values are
#' handled by the fitted workflow. Mutation fields accept `0`, `1`, or variant
#' annotations containing a letter and a residue position.
#'
#' @param newdata A data frame with one row per patient and all required input
#'   columns described by [metabric_input_schema()].
#'
#' @return A character vector of length `nrow(newdata)` containing only
#'   `Death` or `Survived`.
#'
#' @seealso [predict_survival_details()] for class probabilities.
#' @export
#'
#' @examples
#' example_data <- metabric_example_input()
#' predict_survival(example_data[1:2, ])
predict_survival <- function(newdata) {
  results <- predict_survival_details(newdata)
  as.character(results$Predicted_class)
}

#' Predict METABRIC Survival Probabilities and Classes
#'
#' Returns the predicted probabilities of five-year all-cause death and
#' survival together with the classified outcome produced by the bundled
#' XGBoost workflow.
#'
#' @inheritParams predict_survival
#'
#' @return A data frame with one row per patient and three columns:
#'   `Probability_Death`, `Probability_Survived`, and `Predicted_class`.
#'   Probabilities are numeric, and `Predicted_class` contains `Death` or
#'   `Survived`.
#'
#' @seealso [predict_survival()] when only classified outcomes are required.
#' @export
#'
#' @examples
#' example_data <- metabric_example_input()
#' predict_survival_details(example_data[1:2, ])
predict_survival_details <- function(newdata) {
  model <- .load_model()
  metadata <- .load_metadata()
  prepared <- prepare_survival_input(newdata, metadata)
  probabilities <- stats::predict(model, new_data = prepared, type = "prob")
  required_probability_columns <- c(".pred_Death", ".pred_Survived")

  if (!all(required_probability_columns %in% names(probabilities))) {
    stop("Required probability columns are missing.", call. = FALSE)
  }

  if (
    nrow(probabilities) != nrow(newdata) ||
      anyNA(probabilities$.pred_Death) ||
      anyNA(probabilities$.pred_Survived) ||
      any(!is.finite(probabilities$.pred_Death)) ||
      any(!is.finite(probabilities$.pred_Survived)) ||
      any(probabilities$.pred_Death < 0) ||
      any(probabilities$.pred_Death > 1) ||
      any(probabilities$.pred_Survived < 0) ||
      any(probabilities$.pred_Survived > 1)
  ) {
    stop("Invalid prediction probabilities.", call. = FALSE)
  }

  probability_sums <- probabilities$.pred_Death + probabilities$.pred_Survived
  if (any(abs(probability_sums - 1) > 1e-5)) {
    stop("Predicted probabilities do not sum to one.", call. = FALSE)
  }

  predicted_class <- ifelse(
    probabilities$.pred_Death >= metadata$Classification_threshold,
    "Death",
    "Survived"
  )

  data.frame(
    Probability_Death = probabilities$.pred_Death,
    Probability_Survived = probabilities$.pred_Survived,
    Predicted_class = predicted_class,
    stringsAsFactors = FALSE
  )
}
