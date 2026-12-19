PROJECT: MANTIS
VERSION: 1.0
OBJECTIVE: Extend the existing CSV exploration prototype into a simple
actuarial data exploration, modelling and validation application.

CONTEXT

I have developed an initial prototype called Mantis, a browser-based
CSV exploration tool built using HTML, CSS and JavaScript.

The existing prototype is provided in the project files.

The application currently supports:
- Importing CSV datasets.
- Displaying dataset summary statistics.
- Previewing the imported data.
- Creating bar charts, line charts and histograms.
- Selecting grouping variables.
- Selecting numeric measures.
- Calculating sums, averages and record counts.
- Splitting charts by categorical segments.
- Filtering observations by categorical values.
- Defining custom groups of categorical values.

I want to extend this prototype into a simple actuarial modelling tool.

IMPORTANT DESIGN PRINCIPLES

1. Build on the existing prototype rather than starting from scratch.
2. Preserve all existing data exploration functionality.
3. Maintain the existing visual design, colour scheme and branding.
4. Prioritise simplicity, reliability and usability.
5. Keep the statistical modelling engine separate from the interface.
6. Structure the code so that additional modelling functionality
   can be introduced in future versions.
7. Do not implement features beyond those explicitly requested.
8. Use established statistical libraries rather than implementing
   statistical estimation algorithms from scratch.

The objective is to produce a functional first iteration, not a
production-ready modelling platform.


==================================================
1. TECHNOLOGY STACK
==================================================

Refactor the existing application into the following architecture.

Frontend:
- React
- TypeScript
- Tailwind CSS
- Apache ECharts for visualisations

Backend:
- Python
- FastAPI
- Polars for data processing
- statsmodels for statistical modelling

The application should run locally.

The frontend communicates with the Python backend through a local API.

There is no requirement for:
- Cloud hosting
- User authentication
- Database integration
- Multi-user functionality
- Persistent model storage

For this iteration, datasets and fitted models can be maintained
in memory while the application is running.

Keep the architecture modular so that additional functionality
can be introduced later.


==================================================
2. APPLICATION STRUCTURE
==================================================

Organise the application into four workspaces:

1. Data
2. Explore
3. Model
4. Validate

Provide a simple navigation interface that allows the user
to move between these workspaces.

The currently loaded dataset should remain available when
switching between workspaces.

The currently fitted model should also remain available until
it is replaced by another model or the dataset is cleared.

Preserve the visual identity of the existing Mantis prototype.

Avoid unnecessary interface complexity.


==================================================
3. DATA WORKSPACE
==================================================

PURPOSE

Allow the user to import a dataset and inspect missing values.

REQUIRED FEATURES

CSV Import:
- Allow the user to select a CSV file.
- Load the dataset into the Python backend.
- Display the filename.
- Display the number of records.
- Display the number of columns.
- Display the total number of missing values.
- Display a preview of the first 8 records.

Missing Values Report:

Add a simple table showing missing values by column.

The table should contain:

- Column name
- Number of missing values
- Percentage of records with missing values

Missing percentage should be calculated as:

Missing Percentage =
(Number of missing values / Total number of records) * 100

Treat empty strings and null values as missing.

Show all columns, including those with zero missing values.

Allow the user to sort the table by missing value count.

Do not implement any missing value transformations.

EXCLUDED FEATURES

Do not implement:
- Missing value imputation
- Data cleaning
- Variable transformations
- Feature engineering
- Calculated variables
- Data type conversion interfaces

The purpose of this workspace is simply to import the data
and inspect missing values.


==================================================
4. EXPLORE WORKSPACE
==================================================

PURPOSE

Preserve the data exploration functionality from the
existing prototype.

REQUIRED FEATURES

Retain the existing:

- Bar charts
- Line charts
- Histograms
- Group-by selection
- Numeric measure selection
- Sum calculation
- Average calculation
- Record count calculation
- Categorical segment selection
- Categorical filtering
- Custom categorical grouping
- Histogram bin selection
- Histogram frequency and probability options

Preserve the existing behaviour wherever possible.

The user should be able to explore the imported dataset
using the same controls and calculations as the current
prototype.

Do not introduce additional actuarial measures yet.

Specifically, do not implement:
- Claim frequency calculations
- Claim severity calculations
- Pure premium calculations
- Loss ratios
- Exposure-weighted calculations
- Saved chart configurations

These features will be considered in later iterations.


==================================================
5. MODEL WORKSPACE
==================================================

PURPOSE

Allow the user to configure and fit a simple Generalised
Linear Model (GLM).

MODEL CONFIGURATION

Provide controls for selecting:

1. Response variable
2. Model distribution
3. Link function
4. Explanatory variables
5. Optional offset variable

Response Variable:

Allow the user to select a numeric column from the dataset.

Model Distribution:

For the first iteration, support:

- Gaussian
- Poisson
- Gamma
- Tweedie

Link Function:

Provide compatible link functions for each distribution.

Use appropriate default link functions.

Explanatory Variables:

Allow the user to select multiple explanatory variables.

Support:
- Numeric explanatory variables
- Categorical explanatory variables

Categorical variables should be encoded appropriately
for the GLM.

For now, use automatic categorical encoding and
automatic reference-level selection.

Do not provide controls for:
- Reference-level selection
- Factor interactions
- Splines
- Nonlinear transformations
- Variable binning

Offset:

Allow the user to optionally select a numeric column
to use as an offset.

The offset should enter the linear predictor directly.

Do not automatically log-transform the selected offset.

If a user wishes to fit a frequency model with a log-exposure
offset, the dataset must already contain the log-exposure field.

MODEL FITTING

Provide a "Fit Model" button.

When selected:

1. Validate the model configuration.
2. Prepare the model matrix.
3. Fit the GLM using statsmodels.
4. Generate fitted predictions.
5. Calculate model performance metrics.
6. Display the model summary.

Handle invalid model configurations and fitting failures
with clear error messages.

Missing values:

For this iteration, exclude observations with missing or
invalid values in any variable required by the model.

Display the number of observations used in the fit and
the number excluded.

MODEL SUMMARY

Keep the model summary extremely simple.

Display only the following five metrics:

1. Mean Squared Error (MSE)
2. Root Mean Squared Error (RMSE)
3. AMSE
4. Deviance
5. Akaike Information Criterion (AIC)

For MSE:

MSE = mean((Actual - Predicted)^2)

For RMSE:

RMSE = sqrt(MSE)

For AMSE, use the actuarial mean squared error definition
specified below:

AMSE = mean((Actual - Predicted)^2 / Predicted)

Only calculate AMSE where the predicted value is positive.

If AMSE cannot be calculated, display N/A.

Use the fitted model's statistical distribution to calculate
deviance and AIC through statsmodels.

Clearly label all metrics.

Do not display any other model statistics.

EXCLUDED FEATURES

Do not implement:
- Coefficient tables
- Factor relativities
- Factor-level effects
- Confidence intervals
- Standard errors
- Statistical significance tests
- Residual diagnostic charts
- Automated variable selection
- Hyperparameter optimisation
- Cross-validation
- Train/test splitting
- Model comparison
- Model version management

These features will be added in later iterations.


==================================================
6. VALIDATE WORKSPACE
==================================================

PURPOSE

Allow the user to explore actual versus predicted values
after fitting a model.

This is the main new capability of Mantis.

PREDICTION GENERATION

After fitting the GLM:

1. Generate predictions for the observations used in the fit.
2. Add the predictions to the working dataset.
3. Store them in a column called "Model Prediction".
4. Make this column available in the application.

Preserve all original dataset columns.

For observations excluded from fitting, leave the
prediction value missing.

Do not remove excluded observations from the dataset.

VALIDATION INTERFACE

Provide a simple validation chart.

The user should be able to:

1. Select any categorical variable from the dataset.
2. Plot actual values by that variable.
3. Plot predicted values by the same variable.
4. Compare both series on the same line chart.

Importantly, the grouping variable does not need to have
been included as an explanatory variable in the model.

This allows the user to investigate model performance
against variables that were excluded from the model.

ACTUAL VS PREDICTED CALCULATION

For each selected group:

Actual = Sum of observed response values

Predicted = Sum of model predictions

Use the same observations for both calculations.

Exclude observations without valid model predictions
from both the actual and predicted totals.

Display:
- Actual series
- Predicted series

Use two clearly distinguishable colours.

Include:
- Chart title
- Axis labels
- Legend
- Tooltips

Allow the user to change the grouping variable
without refitting the model.

Use Apache ECharts for the visualisation.

MODEL REFITTING

If the user returns to the Model workspace and fits
another model:

1. Replace the existing fitted model.
2. Replace the existing "Model Prediction" column.
3. Update the validation chart using the new predictions.

Only one fitted model should exist at a time.

Do not implement model versioning or comparison yet.


==================================================
7. APPLICATION STATE
==================================================

Maintain the following state:

Dataset:
- Original imported data
- Column names
- Inferred column types
- Missing value statistics

Exploration:
- Selected chart type
- Selected grouping variable
- Selected measure
- Selected aggregation
- Selected filters
- Defined categorical groups

Model:
- Response variable
- Distribution
- Link function
- Selected explanatory variables
- Offset variable
- Fitted model
- Model performance metrics

Validation:
- Predicted values
- Selected validation grouping variable

Ensure that navigating between workspaces does not
unnecessarily reset user selections.

Loading a new dataset should clear the existing fitted
model and predictions.

Clearing the dataset should reset the application.


==================================================
8. USER EXPERIENCE
==================================================

Maintain the existing Mantis visual style.

Use:
- Clean white panels
- Soft green accents
- Rounded corners
- Simple controls
- Clear section headings
- Minimal visual clutter

The application should feel like a lightweight analytical
workbench rather than a complicated statistical platform.

Suggested workflow:

DATA
Import CSV and review missing values.

EXPLORE
Explore observed data using the existing chart controls.

MODEL
Select response, distribution, link and explanatory
variables, then fit the GLM.

VALIDATE
Compare actual and predicted values across any
categorical variable.

The user should be able to return to Model, change
the specification, refit and immediately see the
updated validation results.


==================================================
9. CODE ORGANISATION
==================================================

Use a modular project structure.

Separate:

Frontend:
- Navigation
- Data import
- Data exploration
- Model configuration
- Model summary
- Validation charts

Backend:
- CSV loading
- Data inspection
- Data aggregation
- Model specification
- GLM fitting
- Prediction generation
- Model performance calculations

Avoid placing all application logic in a single file.

Use clear function names and readable code.

Include comments explaining important statistical
calculations.

Ensure that the modelling engine is independent of
the frontend.

This will allow future modelling methods to be added
without redesigning the application.


==================================================
10. IMPLEMENTATION REQUIREMENTS
==================================================

Before implementing the changes:

1. Review the existing prototype carefully.
2. Identify the functionality that can be preserved.
3. Propose a simple project structure.
4. Identify the required frontend and backend components.
5. Implement the application incrementally.

Do not unnecessarily redesign existing functionality.

Prioritise working functionality over architectural
complexity.

Include:
- A requirements.txt file for Python dependencies.
- A package.json file for frontend dependencies.
- A README explaining how to run the application locally.

Provide clear instructions for:

1. Installing dependencies.
2. Starting the Python backend.
3. Starting the frontend.
4. Opening Mantis in a browser.

Ensure the application can run locally without
requiring cloud services.

Add basic tests for:
- Missing value calculations
- CSV loading
- GLM fitting
- Model predictions
- Model performance metrics
- Actual versus predicted aggregation

Do not introduce additional features beyond the
requirements described above.


==================================================
11. SUCCESS CRITERIA
==================================================

The first iteration is successful if I can:

1. Launch Mantis locally.
2. Import a CSV dataset.
3. Review missing values by column.
4. Explore the dataset using the existing charts.
5. Select a response variable.
6. Select a GLM distribution and link function.
7. Select explanatory variables.
8. Fit the model.
9. Review MSE, RMSE, AMSE, Deviance and AIC.
10. Navigate to the validation workspace.
11. Select any categorical variable.
12. View actual and predicted totals on the same line chart.
13. Return to the modelling workspace.
14. Change the model specification.
15. Refit the model.
16. See the updated predictions in the validation workspace.

Do not implement additional functionality at this stage.

The objective is to establish a simple, reliable
end-to-end modelling workflow that can be extended
in future iterations.