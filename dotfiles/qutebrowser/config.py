config.load_autoconfig(False)  # this file is the only source of settings

# minimal UI
c.tabs.show = "multiple"
c.statusbar.show = "in-mode"
c.scrolling.bar = "never"
c.tabs.favicons.show = "never"
c.tabs.indicator.width = 0
c.tabs.title.format = "{audio}{current_title}"
c.tabs.padding = {"top": 2, "bottom": 2, "left": 6, "right": 6}
c.window.hide_decoration = True
c.fonts.default_family = "monospace"
c.fonts.default_size = "10pt"

# dark pages
c.colors.webpage.preferred_color_scheme = "dark"
# force it on sites with no dark theme (changes need a full restart)
c.colors.webpage.darkmode.enabled = True
c.colors.webpage.darkmode.policy.page = "smart"   # leave already-dark pages alone
c.colors.webpage.darkmode.policy.images = "never"  # don't invert pictures

# blocking and annoyances
c.content.blocking.method = "both"
c.content.autoplay = False

c.url.searchengines = {
    "DEFAULT": "https://duckduckgo.com/?q={}",
    "np": "https://search.nixos.org/packages?query={}",
    "gh": "https://github.com/search?q={}",
}

# start page
start = "file://" + str(config.configdir / "start.html")
c.url.start_pages = [start]
c.url.default_page = start

# wallpaper colors from noctalia (the file only exists once its template is on)
if (config.configdir / "noctalia" / "colors.py").exists():
    config.source("noctalia/colors.py")

# wgu stays light so it's readable in the sun
# (keep this below the noctalia colors, which set a black page background)
c.colors.webpage.bg = "white"
with config.pattern("*://*.wgu.edu/*") as wgu:
    wgu.colors.webpage.darkmode.enabled = False
