# Fixed coordinates in inches. The panel has one row slot per geography.
faces <- c("Regular", "Bold", "Black")
for (face in faces) systemfonts::register_font(paste0("TDD", face),
  plain = file.path("assets/fonts/lato", paste0("Lato-", face, ".ttf")))
for (face in faces) sysfonts::font_add(paste0("TDD", face),
  regular = file.path("assets/fonts/lato", paste0("Lato-", face, ".ttf")))
ink <- "#172033"
grey <- "#666666"
natural <- "#B4ABA2"
blue <- "#2455FF"
logo <- "assets/brand/pterosaur-simplified.svg"
width <- 12
height <- 17.8
left <- .4
right <- width - left
start <- 2.45
end <- 10.53
plot_data <- d
plot_data$natural_change <- d$natural_pct
plot_data$migration_change <- d$migration_pct
ticks <- seq(-1, 2.5, .5)
tick_labels <- ifelse(ticks == 0, "0%", paste0(ifelse(ticks > 0, "+", ""), ticks, "%"))
step <- .43
plot_data$y <- 28:1 + c(.38, rep(0,27))
plot_data$base <- with(plot_data, ifelse(natural_change * migration_change > 0, natural_change, 0))
endpoints <- with(plot_data, c(natural_change, base + migration_change))
stopifnot(all(endpoints >= min(ticks)), all(endpoints <= max(ticks)))
bottom <- 2.32
row_y <- function(y) bottom + (y - .5) * step
top <- row_y(max(plot_data$y) + .5)
panel <- ggplot(plot_data) +
  geom_vline(xintercept = ticks, colour = "#E4E6EB", linewidth = .25) +
  geom_vline(xintercept = 0, colour = "#555D68", linewidth = .5) +
  geom_rect(aes(xmin = pmin(0, natural_change), xmax = pmax(0, natural_change),
                ymin = y - .30, ymax = y + .30), fill = natural) +
  geom_rect(aes(xmin = pmin(base, base + migration_change), xmax = pmax(base, base + migration_change),
                ymin = y - .30, ymax = y + .30), fill = blue) +
  coord_cartesian(xlim = range(ticks), ylim = c(.5, max(plot_data$y)+.5), expand = FALSE) +
  theme_data_decoded() + theme_void() + theme(plot.margin = margin(0,0,0,0))
u <- function(x) unit(x,"in")
label <- function(s,x,y,size,face="Regular",col=ink,align="left") {
  grid.text(s,u(x),u(y),just=align,gp=gpar(fontfamily=paste0("TDD",face),fontsize=size,col=col))
}
rule <- function(y) grid.lines(u(c(left,right)),u(y),gp=gpar(col="#D7DAE1"))
field <- function(name,body,y) {
  label(name,left,y,16.5,"Bold",grey)
  text_width <- function(text, face = "Regular") {
    gp <- gpar(fontfamily = paste0("TDD", face), fontsize = 16.5)
    convertWidth(grobWidth(textGrob(text, gp = gp)), "in", valueOnly = TRUE)
  }
  line_left <- left + text_width(name, "Bold") + text_width(" ")
  line <- ""
  for (word in strsplit(body, " ", fixed = TRUE)[[1]]) {
    candidate <- if (nzchar(line)) paste(line, word) else word
    if (nzchar(line) && text_width(candidate) > right - line_left) {
      label(line,line_left,y,16.5,col=grey)
      y <- y - .27
      line_left <- left
      line <- word
    } else {
      line <- candidate
    }
  }
  label(line,line_left,y,16.5,col=grey)
}
totals <- sub("-", "\u2212", sprintf("%+.2f%%", d$total_pct))
near_zero <- d$total_pct != 0 & abs(d$total_pct) < .005
totals[near_zero] <- "\u22480.00%"
italy <- which(d$geo == "IT")
draw <- function(svg=FALSE) {
  grid.newpage()
  # Outline the headline and footer where fallback font widths can cause clipping.
  if (svg) showtext::showtext_begin()
  label("Migration keeps the EU growing",left,height-.48,39,"Black")
  label("despite more deaths than births",left,height-1.047,39,"Black")
  subtitle <- "Natural change and net migration as a percentage of population, 2025"
  label(subtitle,left,height-1.52,22,col=grey)
  if (svg) showtext::showtext_end()
  for (i in 1:2) {
    x <- c(left,3.44)[i]
    grid.rect(u(x+.12),u(top+.99),u(.24),u(.19),gp=gpar(fill=c(natural,blue)[i],col=NA))
    label(c("Natural change","Net migration and adjustments")[i],x+.34,top+.99,18)
  }
  label("Total change",right,top+.18,17,"Bold",align="right")
  label(sub("-", "\u2212", tick_labels),seq(start,end,length.out=length(ticks)),
        top+.54,16,col=grey,align="centre")
  print(panel,vp=viewport(x=u((start+end)/2),y=u((top+bottom)/2),
                          width=u(end-start),height=u(top-bottom)))
  rule(row_y(27.69))
  for (i in seq_len(nrow(d))) {
    y <- row_y(plot_data$y[i])
    label(d$country[i],left,y,17,if(i==1) "Black" else "Regular")
    label(totals[i],right,y,17,if(i==1) "Black" else "Bold",align="right")
  }
  rule(bottom-.05)
  if (svg) showtext::showtext_begin()
  field("Source:", "Eurostat, demo_gind (2025).",2.04)
  italy_note <- if (near_zero[italy]) sprintf("Italy's %s represents a %s of %s residents.",
    totals[italy], if (d$GROW[italy] < 0) "decline" else "gain",
    format(abs(d$GROW[italy]),big.mark=",")) else ""
  notes <- paste(
    "Natural change = births \u2212 deaths. Net migration is calculated as population change not explained by births and deaths.",
    "It also includes corrections and revisions to population figures. Percentages use average annual population."
  )
  field("Notes:", trimws(paste(notes, italy_note)),1.74)
  rule(.93)
  if (svg) showtext::showtext_end()
  if (!svg) grid.raster(png::readPNG(rsvg::rsvg_png(logo,width=360),native=TRUE),
                       u(left+.36),u(.46),width=u(.72),height=u(.72*900/1220))
  label("THE DATA DECODED",left+.86,.46,17)
}
out <- file.path(project,"plots","eu-population-change-2025-percent")
# Render to a fresh file so the PNG device never opens an existing export.
png_path <- tempfile(fileext = ".png")
ragg::agg_png(png_path,width,height,units="in",res=300,background="white")
draw()
dev.off()
stopifnot(file.copy(png_path, paste0(out,".png"), overwrite = TRUE))
unlink(png_path)
path <- paste0(out,".svg")
svglite::svglite(path,width,height,bg="white")
showtext::showtext_opts(nseg = 3)
draw(TRUE)
dev.off()
# Keep the signature as a vector and use the site's Lato family.
svg <- readLines(path,encoding="UTF-8",warn=FALSE)
svg <- gsub('font-family: "Lato";','font-family: "Lato", Arial, sans-serif;',svg,fixed=TRUE)
mark <- grep("<path ",readLines(logo,warn=FALSE),value=TRUE)
stopifnot(length(mark)==1)
svg <- sub("</svg>",sprintf('<svg x="28.8" y="%.4f" width="51.84" height="%.4f" viewBox="20 180 1220 900">%s</svg></svg>',
             72*(height-.46-.36*900/1220),51.84*900/1220,mark),svg,fixed=TRUE)
writeLines(svg,path,useBytes=TRUE)
