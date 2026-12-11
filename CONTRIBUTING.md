# Maintenance Guide

## Reporting a problem

Open a GitHub issue with the package version, R version, operating system, a reproducible example and the complete error message. Do not upload identifiable patient information.

## Changing the package

1. Create a focused branch.
2. Update the relevant function and its roxygen2 documentation.
3. Add or update testthat tests.
4. Run `roxygen2::roxygenise()`, `devtools::test()` and `R CMD check`.
5. Update `NEWS.md` and increment `Version` in `DESCRIPTION` for a functional change.
6. Knit `README.Rmd` again if installation, usage or model results change.
7. Commit the changes and open a pull request.

## Model updates

The bundled model, metadata, example output, Shiny deployment and README performance report must be updated together. A model update requires a full comparison against the previous example outputs and an explanation of every intentional change. Never replace the model without updating the independent test results and classification threshold.

## Availability

The public repository must remain accessible until at least 15 January 2027. Do not delete, rename, make private or otherwise disable the repository during the assessment period.
