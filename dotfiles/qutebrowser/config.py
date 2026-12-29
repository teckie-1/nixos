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
