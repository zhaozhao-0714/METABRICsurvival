# Testing Record

## Local verification

Verified on Windows 11 with R 4.6.1 using the original model dependency versions, including tidymodels 1.5.0, xgboost 3.2.1.1, workflows 1.3.0, parsnip 1.7.0, recipes 1.4.0 and janitor 2.2.1.

- `devtools::test()` passed all automated expectations.
- `R CMD check --no-manual` returned `Status: OK` with zero errors, warnings and notes.
- The source package installed successfully into a separate R library.
- Predictions from the installed package matched all ten supplied example classifications.
- Predicted probabilities matched the supplied example output to a tolerance of 1e-8.
- The compressed bundled model reproduced the original example predictions exactly at the tested tolerance.

## Automated coverage

The test suite covers example-data integrity, the 680-column schema, model metadata, class and probability outputs, supplied-output reproduction, extra columns, cleaned column names, mutation annotations, empty input, non-data-frame input, missing columns, invalid numeric values, missing expression values, unsupported categories and invalid or missing mutation values.

## GitHub publication verification

On 12 December 2026, the public `main` branch was installed using `remotes::install_github()` in an R session without a GitHub token. The installed package reproduced all ten example classes and matched the supplied probabilities to a tolerance of 1e-8.

To repeat the check from a fresh R session:

```r
install.packages("remotes")
remotes::install_github("zhaozhao-0714/METABRICsurvival")
library(METABRICsurvival)
x <- metabric_example_input()
predict_survival(x)
predict_survival_details(x)
```

The expected classes are six `Death` results followed by four `Survived` results. GitHub Actions also runs R CMD check on pushes and pull requests to `main`.
