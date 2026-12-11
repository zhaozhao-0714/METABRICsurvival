test_that("example data and schema are complete", {
  example <- metabric_example_input()
  schema <- metabric_input_schema()
  metadata <- metabric_model_metadata()

  expect_s3_class(example, "data.frame")
  expect_equal(dim(example), c(10L, 680L))
  expect_equal(nrow(schema), 680L)
  expect_setequal(schema$Feature, metadata$Raw_inputs)
  expect_equal(metadata$Prediction_target, "Five-year all-cause survival")
  expect_equal(metadata$Classification_threshold, 0.222)
  expect_true(metadata$Independent_test_evaluated)
})

test_that("class predictions reproduce the supplied example output", {
  example <- metabric_example_input()
  expected <- utils::read.csv(
    system.file("extdata", "example_output.csv", package = "METABRICsurvival"),
    stringsAsFactors = FALSE
  )
  details <- predict_survival_details(example)

  expect_type(predict_survival(example), "character")
  expect_length(predict_survival(example), nrow(example))
  expect_setequal(unique(predict_survival(example)), c("Death", "Survived"))
  expect_named(
    details,
    c("Probability_Death", "Probability_Survived", "Predicted_class")
  )
  expect_equal(details$Probability_Death, expected$Probability_Death, tolerance = 1e-6)
  expect_equal(details$Probability_Survived, expected$Probability_Survived, tolerance = 1e-6)
  expect_equal(details$Predicted_class, expected$Predicted_class)
  expect_equal(
    details$Probability_Death + details$Probability_Survived,
    rep(1, nrow(details)),
    tolerance = 1e-8
  )
  expect_true(all(details$Probability_Death >= 0 & details$Probability_Death <= 1))
})

test_that("valid variations in input are supported", {
  example <- metabric_example_input()[1, ]
  baseline <- predict_survival(example)
  renamed <- example
  names(renamed)[1] <- "Age at Diagnosis"
  expect_equal(predict_survival(renamed), baseline)

  with_extra <- example
  with_extra$ignored_extra_column <- "ignored"
  expect_equal(predict_survival(with_extra), baseline)

  annotated <- example
  annotated$pik3ca_mut <- "H1047R"
  expect_true(predict_survival(annotated) %in% c("Death", "Survived"))
})

test_that("invalid input structures produce informative errors", {
  example <- metabric_example_input()[1, ]
  expect_error(predict_survival(as.list(example)), "Input must be a data.frame")
  expect_error(predict_survival(example[0, ]), "at least one patient")

  missing_column <- example
  missing_column$age_at_diagnosis <- NULL
  expect_error(predict_survival(missing_column), "Missing required input columns")
})

test_that("invalid values produce informative errors", {
  example <- metabric_example_input()[1, ]

  invalid_numeric <- example
  invalid_numeric$age_at_diagnosis <- "not numeric"
  expect_error(predict_survival(invalid_numeric), "Invalid numerical values")

  missing_expression <- example
  missing_expression$brca1 <- NA_real_
  expect_error(predict_survival(missing_expression), "Missing gene expression")

  invalid_category <- example
  invalid_category$er_status <- "Unknown"
  expect_error(predict_survival(invalid_category), "Unsupported categorical values")

  missing_mutation <- example
  missing_mutation$pik3ca_mut <- NA_character_
  expect_error(predict_survival(missing_mutation), "Missing mutation information")

  invalid_mutation <- example
  invalid_mutation$pik3ca_mut <- "invalid"
  expect_error(predict_survival(invalid_mutation), "Invalid mutation annotations")
})
