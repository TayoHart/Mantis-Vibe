args <- commandArgs(trailingOnly = TRUE)
script_arg <- grep("^--file=", commandArgs(), value = TRUE)
script_path <- if (length(script_arg)) sub("^--file=", "", script_arg[[1]]) else ""
script_dir <- if (nzchar(script_path)) dirname(normalizePath(script_path)) else getwd()

source_path <- if (length(args) >= 1) args[[1]] else file.path(script_dir, "insurance_claims.csv")
output_path <- if (length(args) >= 2) args[[2]] else file.path(script_dir, "insurance_claims_synthetic_1m.csv")
row_count <- if (length(args) >= 3) as.integer(args[[3]]) else 1000000L
seed <- if (length(args) >= 4) as.integer(args[[4]]) else 20261219L
chunk_size <- 50000L

if (!file.exists(source_path)) stop("Source CSV not found: ", source_path)
if (is.na(row_count) || row_count < 1L) stop("Row count must be a positive whole number.")
if (is.na(seed)) stop("Seed must be a whole number.")

source_data <- read.csv(
  source_path,
  check.names = FALSE,
  colClasses = "character",
  na.strings = c("", "NA"),
  strip.white = TRUE,
  fileEncoding = "UTF-8"
)
headers <- names(source_data)
source_data[] <- lapply(source_data, function(values) {
  values[is.na(values)] <- ""
  trimws(values)
})

required_fields <- c(
  "months_as_customer", "age", "policy_number", "policy_bind_date", "policy_state",
  "policy_csl", "policy_deductable", "policy_annual_premium", "umbrella_limit",
  "insured_zip", "insured_sex", "insured_education_level", "insured_occupation",
  "insured_hobbies", "insured_relationship", "capital-gains", "capital-loss",
  "incident_date", "incident_type", "collision_type", "incident_severity",
  "authorities_contacted", "incident_state", "incident_city", "incident_location",
  "incident_hour_of_the_day", "number_of_vehicles_involved", "property_damage",
  "bodily_injuries", "witnesses", "police_report_available", "total_claim_amount",
  "injury_claim", "property_claim", "vehicle_claim", "auto_make", "auto_model",
  "auto_year", "fraud_reported", "_c39"
)
missing_fields <- setdiff(required_fields, headers)
if (length(missing_fields)) {
  stop("Source CSV is missing expected columns: ", paste(missing_fields, collapse = ", "))
}

set.seed(seed)

sample_categorical <- function(field, size) {
  values <- source_data[[field]]
  levels <- unique(values)
  if (!length(levels)) return(rep("", size))
  weights <- tabulate(match(values, levels), nbins = length(levels))
  sample(levels, size = size, replace = TRUE, prob = weights)
}

source_numeric <- function(field) {
  values <- source_data[[field]]
  values[values == ""] <- NA_character_
  suppressWarnings(as.numeric(gsub(",", "", values, fixed = TRUE)))
}

sample_discrete_numeric <- function(field, size) {
  values <- source_numeric(field)
  observed <- values[!is.na(values)]
  missing_rate <- mean(is.na(values))
  keep <- runif(size) >= missing_rate
  result <- rep(NA_real_, size)
  if (any(keep) && length(observed)) {
    result[keep] <- as.numeric(sample(as.character(observed), sum(keep), replace = TRUE))
  }
  result
}

sample_smoothed_numeric <- function(field, size, round_to = NULL, preserve_zero = FALSE) {
  values <- source_numeric(field)
  observed <- values[!is.na(values)]
  missing_rate <- mean(is.na(values))
  keep <- runif(size) >= missing_rate
  result <- rep(NA_real_, size)
  draw_count <- sum(keep)
  if (!draw_count || !length(observed)) return(result)

  draws <- rep(NA_real_, draw_count)
  if (preserve_zero) {
    zero_probability <- mean(observed == 0)
    zeros <- runif(draw_count) < zero_probability
    draws[zeros] <- 0
    nonzero_values <- observed[observed != 0]
    if (any(!zeros) && length(nonzero_values)) {
      draws[!zeros] <- as.numeric(quantile(
        nonzero_values,
        probs = runif(sum(!zeros)),
        type = 8,
        names = FALSE
      ))
    } else if (any(!zeros)) {
      draws[!zeros] <- 0
    }
  } else {
    draws <- as.numeric(quantile(
      observed,
      probs = runif(draw_count),
      type = 8,
      names = FALSE
    ))
  }

  if (!is.null(round_to)) draws <- round(draws / round_to) * round_to
  result[keep] <- draws
  result
}

parse_source_dates <- function(field) {
  values <- source_data[[field]]
  values <- values[values != ""]
  formats <- c("%Y-%m-%d", "%m/%d/%Y", "%d/%m/%Y", "%m-%d-%Y")
  parsed <- lapply(values, function(value) {
    for (format in formats) {
      candidate <- as.Date(value, format = format)
      if (!is.na(candidate)) return(candidate)
    }
    stop("Could not parse a date in ", field, ".")
  })
  as.Date(unlist(parsed), origin = "1970-01-01")
}

make_date_pool <- function(field, pool_size) {
  dates <- parse_source_dates(field)
  date_range <- seq(min(dates), max(dates), by = "day")
  pool_size <- min(pool_size, length(date_range))
  pool <- sort(sample(date_range, pool_size, replace = FALSE))
  source_month_weights <- table(format(dates, "%m"))
  pool_months <- format(pool, "%m")
  weights <- as.numeric(source_month_weights[pool_months])
  weights[is.na(weights)] <- 0
  if (sum(weights) == 0) weights <- rep(1, length(pool))
  list(values = format(pool, "%Y-%m-%d"), weights = weights)
}

sample_dates <- function(field, pool, size) {
  missing_rate <- mean(source_data[[field]] == "")
  keep <- runif(size) >= missing_rate
  result <- rep("", size)
  if (any(keep)) {
    result[keep] <- sample(pool$values, sum(keep), replace = TRUE, prob = pool$weights)
  }
  result
}

policy_date_pool <- make_date_pool("policy_bind_date", 1000L)
incident_date_pool <- make_date_pool("incident_date", 100L)

share_source <- cbind(
  injury = source_numeric("injury_claim"),
  property = source_numeric("property_claim"),
  vehicle = source_numeric("vehicle_claim")
)
total_source <- source_numeric("total_claim_amount")
valid_shares <- complete.cases(share_source, total_source) & total_source > 0
share_matrix <- share_source[valid_shares, , drop = FALSE] / total_source[valid_shares]
share_means <- colMeans(share_matrix)
share_variances <- apply(share_matrix, 2, var)
concentration_candidates <- share_means * (1 - share_means) / share_variances - 1
concentration_candidates <- concentration_candidates[
  is.finite(concentration_candidates) & concentration_candidates > 0
]
share_concentration <- if (length(concentration_candidates)) {
  max(5, min(200, median(concentration_candidates)))
} else {
  40
}
share_shapes <- pmax(0.1, share_means * share_concentration)

sample_claim_components <- function(total_values) {
  result <- matrix(NA_real_, nrow = length(total_values), ncol = 3)
  valid <- which(!is.na(total_values))
  if (!length(valid)) return(result)
  draws <- matrix(
    rgamma(length(valid) * 3, shape = rep(share_shapes, each = length(valid))),
    nrow = length(valid),
    ncol = 3
  )
  proportions <- draws / rowSums(draws)
  injury <- round(total_values[valid] * proportions[, 1], -1)
  property <- round(total_values[valid] * proportions[, 2], -1)
  vehicle <- total_values[valid] - injury - property
  result[valid, ] <- cbind(injury, property, vehicle)
  result
}

generate_chunk <- function(size, first_row) {
  data <- setNames(vector("list", length(headers)), headers)

  discrete_fields <- c(
    "months_as_customer", "age", "policy_deductable", "umbrella_limit",
    "incident_hour_of_the_day", "number_of_vehicles_involved",
    "bodily_injuries", "witnesses", "auto_year"
  )
  for (field in discrete_fields) data[[field]] <- sample_discrete_numeric(field, size)

  data[["policy_annual_premium"]] <- sample_smoothed_numeric("policy_annual_premium", size, 0.01)
  data[["capital-gains"]] <- sample_smoothed_numeric("capital-gains", size, 100, preserve_zero = TRUE)
  data[["capital-loss"]] <- sample_smoothed_numeric("capital-loss", size, 100, preserve_zero = TRUE)
  data[["total_claim_amount"]] <- sample_smoothed_numeric("total_claim_amount", size, 10)

  components <- sample_claim_components(data[["total_claim_amount"]])
  data[["injury_claim"]] <- components[, 1]
  data[["property_claim"]] <- components[, 2]
  data[["vehicle_claim"]] <- components[, 3]

  zip_values <- source_numeric("insured_zip")
  zip_values <- zip_values[!is.na(zip_values)]
  zip_missing_rate <- mean(source_data[["insured_zip"]] == "")
  zip_keep <- runif(size) >= zip_missing_rate
  synthetic_zip <- rep(NA_real_, size)
  if (any(zip_keep) && length(zip_values)) {
    synthetic_zip[zip_keep] <- round(runif(
      sum(zip_keep),
      min = min(zip_values),
      max = max(zip_values)
    ))
  }
  data[["insured_zip"]] <- synthetic_zip
  data[["policy_number"]] <- as.numeric(first_row + seq_len(size) - 1L + 99999L)

  data[["policy_bind_date"]] <- sample_dates("policy_bind_date", policy_date_pool, size)
  data[["incident_date"]] <- sample_dates("incident_date", incident_date_pool, size)

  categorical_fields <- c(
    "policy_state", "policy_csl", "insured_sex", "insured_education_level",
    "insured_occupation", "insured_hobbies", "insured_relationship",
    "incident_type", "collision_type", "incident_severity",
    "authorities_contacted", "incident_state", "incident_city",
    "property_damage", "police_report_available", "auto_make", "auto_model",
    "fraud_reported"
  )
  for (field in categorical_fields) data[[field]] <- sample_categorical(field, size)

  location_pool_size <- min(1000L, max(1L, nrow(source_data)))
  data[["incident_location"]] <- paste0(
    "Synthetic location ",
    sample.int(location_pool_size, size, replace = TRUE)
  )
  data[["_c39"]] <- rep("", size)

  as.data.frame(data[headers], check.names = FALSE, stringsAsFactors = FALSE)
}

if (file.exists(output_path)) file.remove(output_path)
first_row <- 1L
while (first_row <= row_count) {
  size <- min(chunk_size, row_count - first_row + 1L)
  chunk <- generate_chunk(size, first_row)
  write.table(
    chunk,
    file = output_path,
    sep = ",",
    row.names = FALSE,
    col.names = first_row == 1L,
    append = first_row != 1L,
    quote = TRUE,
    na = "",
    qmethod = "double",
    fileEncoding = "UTF-8"
  )
  first_row <- first_row + size
  cat(sprintf("Generated %s / %s rows\r", format(first_row - 1L, big.mark = ","), format(row_count, big.mark = ",")))
}
cat(sprintf("\nSynthetic CSV written to: %s\n", normalizePath(output_path, winslash = "/", mustWork = TRUE)))
