# ============================================================
# Figure 4 - Decision dates of each device and its cited predicate
# Data: public dataset (Predicates sheet), one record per device
# Updated 17.12.26 for the R2 revision: axis ends in 2026, larger points with distinct
# 510(k)/De Novo shapes, colour-blind-safe palette, no "Premarket" category, and every
# predicate with a decision date is shown (not only predicates on the FDA AI list).
# ============================================================

library(ggplot2)
library(dplyr)
library(readxl)
library(scales)

# ---- Settings ----
base_dir  <- "."   # run from the repository root (set your working directory there)
data_file <- file.path(base_dir, "data", "fda-neurological-ai-devices.xlsx")
out_dir   <- file.path(base_dir, "figures")

# ---- 1. Load ----
predicates <- read_excel(data_file, sheet = "Predicates")
stopifnot(!anyDuplicated(predicates$`Submission number`))   # one row per device

plot_data <- predicates %>%
  transmute(
    device_date    = as.Date(`Decision date`),
    predicate_date = as.Date(`Predicate decision date`),
    pathway        = factor(`FDA pathway`, levels = c("510(k)", "De Novo")),
    divergence     = case_when(
      `FDA pathway` == "De Novo"                          ~ "De Novo (no predicate)",
      `Predicate divergence` %in% c("High", "Medium", "Low") ~ `Predicate divergence`,
      TRUE                                                ~ "Not rated"
    ),
    divergence = factor(divergence, levels = c("Low", "Medium", "High", "Not rated", "De Novo (no predicate)"))
  ) %>%
  filter(!is.na(device_date)) %>%
  arrange(desc(device_date)) %>%
  mutate(device_index = row_number())

cat("Devices in Figure 4:", nrow(plot_data),
    "| with a predicate date shown:", sum(!is.na(plot_data$predicate_date)), "\n")
print(count(plot_data, pathway, divergence))

# ---- 2. Plot ----
okabe_ito <- c("Low" = "#0072B2", "Medium" = "#E69F00", "High" = "#D55E00",
               "Not rated" = "#999999", "De Novo (no predicate)" = "#000000")
y_min <- as.Date(paste0(format(min(c(plot_data$device_date, plot_data$predicate_date), na.rm = TRUE), "%Y"), "-01-01"))

p <- ggplot(plot_data, aes(x = device_index)) +
  geom_segment(aes(xend = device_index, y = predicate_date, yend = device_date, color = divergence),
               linewidth = 0.4, alpha = 0.6, na.rm = TRUE) +
  geom_point(aes(y = predicate_date, color = divergence), shape = 1, size = 1.8, stroke = 0.6, na.rm = TRUE) +
  geom_point(aes(y = device_date, color = divergence, shape = pathway), size = 2.4) +
  scale_color_manual(values = okabe_ito, drop = FALSE, name = "Predicate divergence") +
  scale_shape_manual(values = c("510(k)" = 16, "De Novo" = 17), name = "FDA pathway (device)") +
  scale_y_date(date_breaks = "2 years", labels = date_format("%Y"),
               limits = c(y_min, as.Date("2026-04-30")), expand = expansion(mult = c(0.01, 0.01))) +
  labs(x = "Devices, ordered by decision date (most recent first)", y = "FDA decision date",
       caption = "Filled symbols: device decision date. Open circles: predicate decision date.") +
  theme_minimal(base_size = 11, base_family = "Arial") +
  theme(panel.grid.major.x = element_blank(), panel.grid.minor = element_blank(),
        panel.grid.major.y = element_line(color = "grey90"), axis.text.x = element_blank(),
        legend.position = "right", plot.caption = element_text(hjust = 0, colour = "grey30"))

print(p)

# ---- 3. Save ----
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
ggsave(file.path(out_dir, "Figure4_predicate_dates.png"), p, width = 10, height = 6, dpi = 300, bg = "white")
ggsave(file.path(out_dir, "Figure4_predicate_dates.pdf"), p, width = 10, height = 6, bg = "white", device = cairo_pdf)
cat("Saved to", out_dir, "\n")
