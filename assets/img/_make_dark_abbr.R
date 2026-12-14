# Recolor near-black ink in wzb-dots-abbr.png to white for dark mode.
library(magick)
library(png)

src <- "c:/WZB Dropbox/Macartan Humphreys/5_github/www/assets/img/wzb-dots-abbr.png"
out_path <- "c:/WZB Dropbox/Macartan Humphreys/5_github/www/assets/img/wzb-dots-abbr-dark.png"
prev <- "c:/WZB Dropbox/Macartan Humphreys/5_github/www/assets/img/_preview"
dir.create(prev, showWarnings = FALSE)

tmp <- tempfile(fileext = ".png")
image_write(image_read(src), tmp)
arr <- readPNG(tmp)
r <- arr[, , 1]
g <- arr[, , 2]
b <- arr[, , 3]
a <- arr[, , 4]
luma <- 0.299 * r + 0.587 * g + 0.114 * b
is_ink <- (a > 0.2) & (luma < 0.35) &
  (abs(r - g) < 0.08) & (abs(g - b) < 0.08) & (abs(r - b) < 0.08)
cat("ink pixels:", sum(is_ink), " chroma pixels:", sum(a > 0.2 & !is_ink), "\n")
r[is_ink] <- 1
g[is_ink] <- 1
b[is_ink] <- 1
out <- array(c(r, g, b, a), dim = dim(arr))
writePNG(out, out_path)

im <- image_read(out_path)
iw <- image_info(im)$width
ih <- image_info(im)$height
image_write(
  image_composite(image_blank(iw, ih, "#1a1a1a"), im),
  file.path(prev, "final_abbr_darkmode_on_dark.png")
)
cat("wrote", out_path, "\n")
