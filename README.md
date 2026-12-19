# Mantis CSV explorer

A small, dependency-free CSV visualization prototype for pricing actuaries. Compare premiums, claim costs, and experience across segments. It runs as a static HTML file and processes imported data in the browser; it does not upload or save the CSV.

## Try it

1. Put `index.html` in the approved shared network folder.
2. Open `index.html` in a current version of Edge or Chrome.
3. Choose a CSV file, then use the chart controls to group records and compare a measure.

Each colleague imports the CSV separately. The app does not share datasets, charts, or saved analyses between users. The browser may show a security warning when opening files from a network location; follow your organization's guidance, and do not bypass security controls.

Vertical bar and line charts group records by a category and show the sum, average, or record count for a numeric measure. Their optional segment selector splits the chart into series for categorical values; when a segment has more than 10 values, the most common nine are shown individually and the rest are combined as Other. Define groups to combine selected x-axis values under a named label; groups are specific to their x-axis field and can be applied, edited, removed, or reset. Values not assigned to a group remain separate. Group definitions are held in page memory and reset when a new CSV is loaded or the page is reloaded. The optional categorical filter displays a checkbox for each distinct value and applies the selected values before calculating the chart. Histograms use a numeric distribution variable, let you choose frequency or probability (each bin's share of valid records), and allow 1-100 bins. Blank or non-numeric values are excluded from histograms. Numeric columns are detected from their values, so check the selected field before interpreting a chart. The table preview shows only the first eight records.

This prototype has no authentication or centralized access controls. Keep the HTML and CSV in an appropriately permissioned location, and use only data approved for this type of local analysis.
