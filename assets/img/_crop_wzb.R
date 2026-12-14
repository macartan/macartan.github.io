# Crop transparent WZB logo variants from the English horizontal web asset.
# Home: WZB abbreviation + colored dots (no full wordmark).
# Inner: colored dots only.
library(magick)

src_path <- "c:/WZB Dropbox/Macartan Humphreys/5_github/www/assets/img/WZB_withoutlettering_horizontal_Web_engl.png"
out_dir <- "c:/WZB Dropbox/Macartan Humphreys/5_github/www/assets/img"
prev <- file.path(out_dir, "_preview")
dir.create(prev, showWarnings = FALSE)

img <- image_read(src_path)
info <- image_info(img)
w <- info$width   # 720
h <- info$height  # 186
cat(sprintf("source %dx%d\n", w, h))

# Wordmark sits in lower ~38%; keep upper band for abbr+dots.
# Tuned from previews: height 115 (~62%) cleanly excludes "Berlin Social Science Center".
top_h <- 115
abbr_dots <- image_crop(img, geometry_area(width = w, height = top_h, x_off = 0, y_off = 0))
abbr_dots <- image_trim(abbr_dots, fuzz = 1)

# Dots-only: right portion of top band. Chroma starts ~58% across.
dots_x <- 420
dots <- image_crop(img, geometry_area(width = w - dots_x, height = top_h, x_off = dots_x, y_off = 0))
dots <- image_trim(dots, fuzz = 1)

# Small padding so logos aren't flush against the crop edge
pad <- function(im, px = 8) {
  image_border(im, color = "none", geometry = sprintf("%dx%d", px, px))
}
abbr_dots <- pad(abbr_dots, 6)
dots <- pad(dots, 6)

# Final assets (transparent PNG)
out_abbr <- file.path(out_dir, "wzb-dots-abbr.png")
out_dots <- file.path(out_dir, "wzb-dots.png")
image_write(abbr_dots, out_abbr, format = "png")
image_write(dots, out_dots, format = "png")

# Previews on light / dark for visual QA
save_preview <- function(im, stem) {
  iw <- image_info(im)$width
  ih <- image_info(im)$height
  image_write(image_composite(image_blank(iw, ih, "white"), im),
              file.path(prev, paste0(stem, "_on_white.png")))
  image_write(image_composite(image_blank(iw, ih, "#1a1a1a"), im),
              file.path(prev, paste0(stem, "_on_dark.png")))
}
save_preview(abbr_dots, "final_abbr")
save_preview(dots, "final_dots")

cat(sprintf("wrote %s (%dx%d)\n", out_abbr, image_info(abbr_dots)$width, image_info(abbr_dots)$height))
cat(sprintf("wrote %s (%dx%d)\n", out_dots, image_info(dots)$width, image_info(dots)$height))
