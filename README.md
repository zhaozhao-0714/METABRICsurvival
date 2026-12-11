
# METABRICsurvival

[![R-CMD-check](https://github.com/zhaozhao-0714/METABRICsurvival/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/zhaozhao-0714/METABRICsurvival/actions/workflows/R-CMD-check.yaml)

**Reproducible five-year all-cause survival prediction using the
METABRIC breast cancer dataset.**

`METABRICsurvival` provides an installable R interface to the XGBoost
classifier used in the [BIO215 Shiny
application](https://yanxi215.shinyapps.io/BIO215_shiny/). The package
bundles the trained workflow, preprocessing rules, feature-engineering
steps, classification threshold, example patient records and model
evaluation results. Its main output is the classified outcome `Death` or
`Survived`, rather than probabilities alone.

The model uses the [Breast Cancer Gene Expression Profiles
(METABRIC)](https://www.kaggle.com/datasets/raghadalharbi/breast-cancer-gene-expression-profiles-metabric)
dataset. It is intended for education and research only and must not be
used for clinical diagnosis or treatment decisions.

## Installation

Install the released package directly from its public GitHub repository:

``` r
install.packages("remotes")
remotes::install_github("zhaozhao-0714/METABRICsurvival")
```

Then load the package:

``` r
library(METABRICsurvival)
```

## Quick start

The package includes ten example patient records with all required input
columns. The main prediction function returns one class per patient:

``` r
example_data <- metabric_example_input()
predict_survival(example_data)
```

    ##  [1] "Death"    "Death"    "Death"    "Death"    "Death"    "Death"   
    ##  [7] "Survived" "Survived" "Survived" "Survived"

Use `predict_survival_details()` when both probabilities and classified
outcomes are needed:

``` r
detailed_predictions <- predict_survival_details(example_data)
data.frame(
  Patient = seq_len(nrow(example_data)),
  detailed_predictions,
  check.names = FALSE
)
```

    ##    Patient Probability_Death Probability_Survived Predicted_class
    ## 1        1        0.66744566            0.3325543           Death
    ## 2        2        0.49986795            0.5001321           Death
    ## 3        3        0.42657971            0.5734203           Death
    ## 4        4        0.38117906            0.6188209           Death
    ## 5        5        0.77262998            0.2273700           Death
    ## 6        6        0.33498541            0.6650146           Death
    ## 7        7        0.05155547            0.9484445        Survived
    ## 8        8        0.10274480            0.8972552        Survived
    ## 9        9        0.11941549            0.8805845        Survived
    ## 10      10        0.07672794            0.9232721        Survived

For new patient data, read a CSV file and pass the resulting data frame
directly to the function:

``` r
new_patients <- read.csv(
  "new_patients.csv",
  check.names = FALSE,
  na.strings = c("", "NA")
)
new_predictions <- predict_survival_details(new_patients)
write.csv(new_predictions, "predictions.csv", row.names = FALSE)
```

## Input requirements

The model requires 680 raw input columns per patient. Extra columns are
ignored, and input names are cleaned with `janitor::make_clean_names()`
before matching. Gene expression and mutation fields must be complete.
Missing values permitted in clinical fields are processed by the fitted
workflow.

| Feature group | Number of columns | Input convention |
|----|---:|----|
| Numerical clinical | 5 | Numeric values |
| Categorical clinical or molecular | 13 | Supported categorical levels |
| Gene expression | 489 | Complete numeric expression profiles |
| Gene mutation | 173 | `0`, `1`, or variant annotations containing a letter and residue position |

The complete machine-readable schema is available through:

``` r
schema <- metabric_input_schema()
head(schema)
```

    ##                        Feature                      Feature_type Data_type
    ## 1             age_at_diagnosis                Numerical clinical   Numeric
    ## 2                  cellularity Categorical clinical or molecular Character
    ## 3    pam50_claudin_low_subtype Categorical clinical or molecular Character
    ## 4                    er_status Categorical clinical or molecular Character
    ## 5    neoplasm_histologic_grade Categorical clinical or molecular Character
    ## 6 her2_status_measured_by_snp6 Categorical clinical or molecular Character
    ##   Required_column Missing_value_allowed
    ## 1            TRUE                  TRUE
    ## 2            TRUE                  TRUE
    ## 3            TRUE                  TRUE
    ## 4            TRUE                  TRUE
    ## 5            TRUE                  TRUE
    ## 6            TRUE                  TRUE
    ##                                    Accepted_values
    ## 1                                          Numeric
    ## 2                              High; Low; Moderate
    ## 3 Basal; claudin-low; Her2; LumA; LumB; NC; Normal
    ## 4                               Negative; Positive
    ## 5                                          1; 2; 3
    ## 6                              GAIN; LOSS; NEUTRAL

Eight engineered predictors are generated internally: tumour-node
interaction, triple-negative status, hormone-receptor positivity,
cell-cycle expression score, DNA-repair expression score, recorded
mutation burden, DNA-repair mutation burden and PI3K-pathway mutation
burden.

## Model and classification rule

``` r
metadata <- metabric_model_metadata()
settings <- data.frame(
  Setting = c(
    "Algorithm", "Prediction target", "Training patients", "Raw inputs",
    "Engineered features", "Encoded predictors", "Classification threshold",
    "Threshold selection", "Random seed"
  ),
  Value = c(
    metadata$Algorithm,
    metadata$Prediction_target,
    metadata$Training_samples,
    metadata$Raw_input_count,
    metadata$Engineered_feature_count,
    metadata$Encoded_predictor_count,
    metadata$Classification_threshold,
    metadata$Threshold_selection_method,
    metadata$Random_seed
  )
)
knitr::kable(settings, row.names = FALSE)
```

| Setting                  | Value                        |
|:-------------------------|:-----------------------------|
| Algorithm                | XGBoost                      |
| Prediction target        | Five-year all-cause survival |
| Training patients        | 1474                         |
| Raw inputs               | 680                          |
| Engineered features      | 8                            |
| Encoded predictors       | 677                          |
| Classification threshold | 0.222                        |
| Threshold selection      | Maximum Youden J             |
| Random seed              | 215                          |

A patient is classified as `Death` when the predicted death probability
is greater than or equal to **0.222**, and as `Survived` otherwise. This
threshold was selected using the maximum Youden J statistic in
cross-validation. The test set contains 370 patients and has a death
prevalence of 22.4%.

## Model performance

### Cross-validation and independent test results

Cross-validation results are pooled out-of-fold predictions from 1,474
training patients. Independent test results are from the held-out set of
370 patients; they are not training-set resubstitution estimates.

``` r
cv <- metadata$CV_performance
cv_threshold <- metadata$CV_threshold_performance
test <- metadata$Independent_test_performance
metric_names <- c(
  "AUROC", "AUPRC", "Brier_score", "Accuracy", "Balanced_accuracy",
  "Sensitivity", "Specificity", "Precision", "NPV", "F1"
)
performance <- data.frame(
  Metric = metric_names,
  Cross_validation = c(
    cv$AUROC, cv$AUPRC, cv$Brier_score, cv_threshold$Accuracy,
    cv_threshold$Balanced_accuracy, cv_threshold$Sensitivity,
    cv_threshold$Specificity, cv_threshold$Precision, cv_threshold$NPV,
    cv_threshold$F1
  ),
  Independent_test = as.numeric(test[1, metric_names])
)
knitr::kable(performance, digits = 3, row.names = FALSE)
```

| Metric            | Cross_validation | Independent_test |
|:------------------|-----------------:|-----------------:|
| AUROC             |            0.780 |            0.717 |
| AUPRC             |            0.487 |            0.458 |
| Brier_score       |            0.143 |            0.152 |
| Accuracy          |            0.722 |            0.700 |
| Balanced_accuracy |            0.725 |            0.661 |
| Sensitivity       |            0.729 |            0.590 |
| Specificity       |            0.720 |            0.732 |
| Precision         |            0.428 |            0.389 |
| NPV               |            0.903 |            0.861 |
| F1                |            0.539 |            0.469 |

### Independent test confidence intervals

Confidence intervals were calculated from 2,000 valid bootstrap
iterations.

``` r
ci <- metadata$Independent_test_CI
selected_ci <- ci[ci$Metric %in% metric_names, c("Metric", "Estimate_with_CI")]
knitr::kable(selected_ci, col.names = c("Metric", "Estimate (95% CI)"), row.names = FALSE)
```

| Metric            | Estimate (95% CI)   |
|:------------------|:--------------------|
| AUROC             | 0.717 (0.652–0.782) |
| AUPRC             | 0.458 (0.374–0.557) |
| Brier_score       | 0.152 (0.138–0.166) |
| Accuracy          | 0.700 (0.651–0.746) |
| Balanced_accuracy | 0.661 (0.601–0.722) |
| Sensitivity       | 0.590 (0.482–0.699) |
| Specificity       | 0.732 (0.683–0.784) |
| Precision         | 0.389 (0.326–0.453) |
| NPV               | 0.861 (0.829–0.894) |
| F1                | 0.469 (0.396–0.544) |

<figure>
<img src="man/figures/independent_test_performance.png"
alt="Independent test-set estimates with 95% bootstrap confidence intervals" />
<figcaption aria-hidden="true">Independent test-set estimates with 95%
bootstrap confidence intervals</figcaption>
</figure>

### Confusion matrix at the selected threshold

``` r
confusion <- data.frame(
  Actual = c("Death", "Survived"),
  Predicted_Death = c(test$TP, test$FP),
  Predicted_Survived = c(test$FN, test$TN)
)
knitr::kable(confusion, row.names = FALSE)
```

| Actual   | Predicted_Death | Predicted_Survived |
|:---------|----------------:|-------------------:|
| Death    |              49 |                 34 |
| Survived |              77 |                210 |

The independent test sensitivity is 0.590 and specificity is 0.732. The
threshold therefore favours identification of deaths over specificity,
but 41.0% of observed deaths remain false negatives. This limitation
must be considered when interpreting the classifier.

## Model interpretation

Exact TreeSHAP was computed on the death log-odds scale. The most
influential predictors include the Nottingham prognostic index,
tumour-node interaction, FLT3 expression, age at diagnosis and
cell-cycle expression score.

``` r
top_shap <- metadata$Top_SHAP_features[1:10, c(
  "Rank", "Feature_label", "Category", "Mean_absolute_SHAP",
  "Relative_importance"
)]
knitr::kable(top_shap, digits = 4, row.names = FALSE)
```

| Rank | Feature_label | Category | Mean_absolute_SHAP | Relative_importance |
|---:|:---|:---|---:|---:|
| 1 | Nottingham prognostic index | Clinical | 0.3784 | 0.1220 |
| 2 | Tumour-node interaction | Engineered | 0.1812 | 0.0584 |
| 3 | FLT3 expression | Gene expression | 0.1672 | 0.0539 |
| 4 | Age at diagnosis | Clinical | 0.1060 | 0.0342 |
| 5 | MAPT expression | Gene expression | 0.1040 | 0.0335 |
| 6 | Tumour size | Clinical | 0.0929 | 0.0299 |
| 7 | MAGEA8 expression | Gene expression | 0.0677 | 0.0218 |
| 8 | E2F2 expression | Gene expression | 0.0643 | 0.0207 |
| 9 | DLEC1 expression | Gene expression | 0.0612 | 0.0197 |
| 10 | NR2F1 expression | Gene expression | 0.0573 | 0.0185 |

<figure>
<img src="man/figures/top_shap_features.png"
alt="Top 15 predictors by mean absolute SHAP value" />
<figcaption aria-hidden="true">Top 15 predictors by mean absolute SHAP
value</figcaption>
</figure>

Gene-expression features collectively account for approximately 70.8% of
total absolute SHAP contribution, followed by clinical features (20.8%)
and engineered features (6.3%). These values describe model behaviour
and do not establish biological causality.

## Reproducibility

The model was trained with R 4.5.1 and random seed 215. The original
dependency versions are bundled below.

``` r
versions <- utils::read.csv(
  system.file("extdata", "package_versions.csv", package = "METABRICsurvival")
)
knitr::kable(versions, row.names = FALSE)
```

| Package    | Version |
|:-----------|:--------|
| tidyverse  | 2.0.0   |
| tidymodels | 1.5.0   |
| xgboost    | 3.2.1.1 |
| janitor    | 2.2.1   |
| recipes    | 1.4.0   |
| workflows  | 1.3.0   |
| parsnip    | 1.7.0   |
| hardhat    | 1.4.4   |
| dplyr      | 1.2.1   |
| readr      | 2.2.0   |
| tibble     | 3.3.1   |
| stringr    | 1.6.0   |
| purrr      | 1.2.2   |
| rlang      | 1.3.0   |
| vctrs      | 0.7.3   |

Model metadata, including calibration metrics, SHAP validation and
feature-group contributions, can be inspected with
`metabric_model_metadata()`.

## Limitations and responsible use

- The model has not been validated on an external patient cohort.
- The independent test sensitivity is limited, and the classifier should
  not be treated as a clinical decision rule.
- The dataset and derived predictions may reflect cohort-specific
  biases.
- SHAP associations explain model output but do not demonstrate causal
  mechanisms.
- The intended use is education and research only.

## Authors and licence

- **Lingqin Meng** — Role 1: model development —
  <lingqin.meng24@student.xjtlu.edu.cn>
- **Yanxi Ma** — Role 2: Shiny application —
  <yanxi.ma24@student.xjtlu.edu.cn>
- **Zhaoquan Zhang** — Role 3: R package and GitHub maintenance —
  <zhaoquan.zhang24@student.xjtlu.edu.cn>

MIT © 2026 Lingqin Meng, Yanxi Ma and Zhaoquan Zhang
