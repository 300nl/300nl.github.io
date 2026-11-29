#!/usr/bin/env ruby
# 300NL — static site builder.
#
#     ruby build.rb        -> writes the finished website into ./public
#
# Edit the CONFIG / PACKAGES / BOOKED_DATES sections below, then re-run.
# Upload the contents of ./public to any static host (Netlify, Cloudflare Pages, GitHub Pages…).
# Uses only the Ruby that comes with every Mac — nothing to install.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8
require "json"
require "cgi"
require "date"
require "fileutils"

# =====================================================================
# 1. BUSINESS SETTINGS — replace every value marked  <-- CHANGE
# =====================================================================
CONFIG = {
  "BRAND" => "300NL",
  "COMPANY" => "300NL",
  "TAGLINE" => "1953 Bentley · Photo &amp; Event Car",
  "SITE_URL" => "https://300nl.github.io",           # <-- your web address (no trailing slash)
  # Leave "" when the site lives at the root of its address (a custom domain, or a username.github.io repo).
  # For a GitHub project address like https://USERNAME.github.io/REPO set this to "/REPO"
  # and SITE_URL to "https://USERNAME.github.io/REPO".
  "BASE_PATH" => "",
  "PHONE" => "(440) 665-2600",
  "PHONE_E164" => "+14406652600",
  "EMAIL" => "support@spectreind.com",
  "HOST_NAME" => "Chris",                             # <-- CHANGE (owner name shown on the listing)
  "HOST_INITIAL" => "C",
  "CITY" => "Solon",
  "REGION" => "OH",
  "POSTAL" => "44139",
  "LAT" => 41.3898,
  "LNG" => -81.4412,
  "RADIUS_MI" => 25,
  # Where booking requests go. Leave "" to open the visitor's email app instead.
  # Free option: create a form at https://formspree.io and paste its URL, e.g. "https://formspree.io/f/abcdwxyz"
  "FORM_ENDPOINT" => "",                              # <-- CHANGE
  "DEPOSIT_PCT" => 30,
  "BALANCE_DAYS" => 14,    # balance due this many days before the event
  "MIN_LEAD_DAYS" => 2,    # online requests must be at least this many days out
  # PRICING — one rate card for every service.   <-- CHANGE if your rates change
  "HOURLY_RATE" => 300,     # per hour the car is on site
  "MINIMUM" => 750,         # minimum charge for any booking
  "FULL_DAY" => 2000,       # flat full-day rate (caps the hourly total)
  "FULL_DAY_HOURS" => 8,    # how many hours a "full day" covers
  "DEFAULT_HOURS" => 3,     # hours pre-selected in the price calculator
  "CAR_COLOR" => "Two-tone dark green and sage green, whitewall tyres",
  "INSTAGRAM" => "",                                  # <-- optional: full profile URL
  "FACEBOOK" => "",                                   # <-- optional: full page URL
  "GOOGLE_BUSINESS" => "",                            # <-- optional: Google Business Profile URL
}

# Services offered. All use the same rate card set in CONFIG (HOURLY_RATE / MINIMUM / FULL_DAY).
# The car is a parked photo prop / display piece. It does not carry passengers.
PACKAGES = [
  { "id" => "wedding", "name" => "Wedding Photo Car",
    "blurb" => "The Bentley parked and staged at your ceremony or reception venue as a backdrop for portraits and guest photos.",
    "includes" => ["Delivery & set-up at your venue", "Staged where your photographer wants it",
                   "Couple may sit inside for portraits", "White ribbons on request", "Attendant on site the whole time"] },
  { "id" => "prom", "name" => "Prom & Homecoming Photos",
    "blurb" => "The centrepiece for your pre-dance photo session at a home, park or group meet-up.",
    "includes" => ["Delivery & set-up at the photo spot", "Group and couple photos with the car",
                   "Students may sit inside for photos", "Attendant on site the whole time", "Great for groups of any size"] },
  { "id" => "photo", "name" => "Photo & Video Shoot",
    "blurb" => "Engagement, senior, fashion, brand and social-media shoots with a true 1950s classic.",
    "includes" => ["Delivery & positioning on location", "Interior & exterior access for shots",
                   "Doors, boot and bonnet opened on request", "Attendant keeps it polished between setups", "Personal-use images included"] },
  { "id" => "film", "name" => "Film, TV & Commercial",
    "blurb" => "A period-correct picture car for film, TV, music videos and advertising.",
    "includes" => ["Delivery & positioning on set", "Attendant / car wrangler on set", "Period-accurate 1950s British saloon",
                   "Commercial usage by agreement", "Certificate of insurance on request"] },
  { "id" => "event", "name" => "Event Display",
    "blurb" => "A show-stopping display piece for galas, corporate events, grand openings, parties and celebrations.",
    "includes" => ["Delivery & set-up indoors or out", "Stanchions & rope on request", "Guests can take photos with the car",
                   "Attendant on site the whole time", "Branded signage by arrangement"] },
]

# Dates already reserved (YYYY-MM-DD). Visitors who pick these see "already reserved".   <-- CHANGE
BOOKED_DATES = [
  # "2027-06-12",
]

# Towns around Solon [name, lat, lng]. Only those within RADIUS_MI (straight-line) are published.
TOWNS = [
  ["Cleveland", 41.4993, -81.6944], ["Akron", 41.0814, -81.5190], ["Solon", 41.3898, -81.4412],
  ["Chagrin Falls", 41.4303, -81.3907], ["Bainbridge", 41.3889, -81.3390], ["Aurora", 41.3175, -81.3454],
  ["Twinsburg", 41.3126, -81.4401], ["Hudson", 41.2401, -81.4407], ["Macedonia", 41.3137, -81.5085],
  ["Stow", 41.1595, -81.4404], ["Cuyahoga Falls", 41.1339, -81.4846], ["Kent", 41.1537, -81.3579],
  ["Streetsboro", 41.2392, -81.3459], ["Beachwood", 41.4645, -81.5088], ["Pepper Pike", 41.4781, -81.4637],
  ["Moreland Hills", 41.4478, -81.4276], ["Orange", 41.4398, -81.4801], ["Hunting Valley", 41.4767, -81.4029],
  ["Gates Mills", 41.5175, -81.4037], ["Shaker Heights", 41.4739, -81.5371], ["Cleveland Heights", 41.5200, -81.5562],
  ["Lyndhurst", 41.5201, -81.4887], ["Mayfield Heights", 41.5192, -81.4579], ["Bedford", 41.3931, -81.5365],
  ["Independence", 41.3687, -81.6379], ["Brecksville", 41.3198, -81.6268], ["Broadview Heights", 41.3139, -81.6851],
  ["Northfield", 41.3456, -81.5282], ["Peninsula", 41.2412, -81.5490], ["Richfield", 41.2398, -81.6382],
  ["Chesterland", 41.5223, -81.3379], ["Kirtland", 41.6290, -81.3615], ["Mentor", 41.6662, -81.3396],
  ["Willoughby", 41.6398, -81.4065], ["Lakewood", 41.4820, -81.7982], ["Parma", 41.4048, -81.7229],
  ["Garfield Heights", 41.4170, -81.6060], ["Tallmadge", 41.1014, -81.4418], ["Fairlawn", 41.1278, -81.6098],
  ["Bath", 41.1720, -81.6390],
]
MAP_LABELS = ["Cleveland", "Akron", "Solon", "Chagrin Falls", "Hudson", "Kent", "Mentor", "Lakewood",
              "Beachwood", "Aurora", "Brecksville", "Cuyahoga Falls"]

NAV = [
  ["Weddings", "/wedding-photo-car/"],
  ["Prom Photos", "/prom-photo-car/"],
  ["Photo &amp; Film", "/photo-shoot-car-rental/"],
  ["Events", "/event-display-car/"],
  ["Cleveland", "/cleveland-classic-car-rental/"],
  ["Akron", "/akron-classic-car-rental/"],
  ["FAQ", "/faq/"],
]

# =====================================================================
# 2. BUILD (no need to edit below this line)
# =====================================================================
ROOT = File.expand_path(__dir__)
SRC = File.join(ROOT, "src")
OUT = File.join(ROOT, "public")
TODAY = Date.today.iso8601
C = CONFIG

def h(s) CGI.escapeHTML(s.to_s) end

def money(n)
  "$" + n.round.to_s.reverse.scan(/\d{1,3}/).join(",").reverse
end

def miles(lat, lng)
  r = 3958.8
  rad = Math::PI / 180
  p1 = C["LAT"] * rad
  p2 = lat * rad
  dp = p2 - p1
  dl = (lng - C["LNG"]) * rad
  a = Math.sin(dp / 2)**2 + Math.cos(p1) * Math.cos(p2) * Math.sin(dl / 2)**2
  2 * r * Math.asin(Math.sqrt(a))
end

TOWNS_IN = TOWNS.map { |n, la, lo| [n, la, lo, miles(la, lo)] }
                .select { |t| t[3] <= C["RADIUS_MI"] }
                .sort_by { |t| t[3] }
MIN_PRICE = C["MINIMUM"]
MAX_PRICE = C["FULL_DAY"]

def price_for(hours)
  [[hours * C["HOURLY_RATE"], C["MINIMUM"]].max, C["FULL_DAY"]].min
end

def rate_line
  "#{money(C["HOURLY_RATE"])}/hour · #{money(C["MINIMUM"])} minimum · #{money(C["FULL_DAY"])} full day"
end

# ---------- generated HTML snippets ----------
def town_list_html
  items = TOWNS_IN.map { |n, _, _, d| "<li>#{h n} <span>· #{d < 1 ? "home base" : "~#{d.round} mi"}</span></li>" }.join
  %(<ul class="town-list">#{items}</ul>)
end

def area_map_svg
  k = 4.0 # px per km
  xy = lambda { |lat, lng| [200 + (lng - C["LNG"]) * 83.4 * k, 200 - (lat - C["LAT"]) * 111.0 * k] }
  shore = [[41.47, -81.95], [41.49, -81.82], [41.50, -81.70], [41.53, -81.65], [41.58, -81.56],
           [41.64, -81.47], [41.69, -81.38], [41.73, -81.30], [41.77, -81.18], [41.80, -81.05]]
  pts = shore.map { |a, b| xy.call(a, b) }
  path_pts = [[-20, pts.first[1]]] + pts + [[420, pts.last[1]]]
  lake = "M -20 -20 " + path_pts.map { |x, y| "L #{x.round} #{y.round}" }.join(" ") + " L 420 -20 Z"
  r = C["RADIUS_MI"] * 1.609 * k
  dots = []
  labels = []
  TOWNS_IN.each do |n, la, lo, _|
    x, y = xy.call(la, lo)
    big = %w[Cleveland Akron Solon].include?(n)
    dots << %(<circle cx="#{x.round}" cy="#{y.round}" r="#{big ? 5 : 2.6}" fill="#{big ? '#a8834a' : '#1d4a3f'}"/>)
    next unless MAP_LABELS.include?(n)
    anchor = x < 200 && n != "Solon" ? "end" : "start"
    dx = anchor == "end" ? -7 : 7
    labels << %(<text x="#{(x + dx).round}" y="#{(y + 4).round}" text-anchor="#{anchor}" font-size="#{big ? 13 : 10.5}" font-weight="#{big ? 700 : 500}" fill="#12302a">#{n}</text>)
  end
  <<~SVG
    <figure class="area-map" style="margin:0">
    <svg viewBox="0 0 400 400" role="img" aria-labelledby="map-t">
    <title id="map-t">Service area map: #{C["RADIUS_MI"]}-mile radius around #{C["CITY"]}, Ohio, covering Cleveland and Akron</title>
    <rect width="400" height="400" fill="#f3efe4"/>
    <path d="#{lake}" fill="#cfe0e3"/>
    <text x="250" y="28" font-family="Inter, sans-serif" font-size="12" font-style="italic" fill="#4d6e74">Lake Erie</text>
    <circle cx="200" cy="200" r="#{r.round}" fill="rgba(168,131,74,.10)" stroke="#a8834a" stroke-width="1.5" stroke-dasharray="5 4"/>
    #{dots.join}
    <g font-family="Inter, sans-serif">#{labels.join}</g>
    <text x="200" y="#{[(200 + r + 16).round, 394].min}" text-anchor="middle" font-family="Inter, sans-serif" font-size="11" fill="#5d5a53">#{C["RADIUS_MI"]}-mile radius from #{C["CITY"]} — delivery included</text>
    </svg>
    <figcaption class="small muted" style="padding:6px 4px 0">Schematic map. Distances are straight-line from #{C["CITY"]}, OH; venues just outside the circle are often possible for a small delivery fee.</figcaption>
    </figure>
  SVG
end

SERVICE_PAGES = {
  "wedding" => "/wedding-photo-car/", "prom" => "/prom-photo-car/", "photo" => "/photo-shoot-car-rental/",
  "film" => "/photo-shoot-car-rental/", "event" => "/event-display-car/",
}

# Single rate card shown once per page (same price for every service).
def rate_card_html
  <<~HTML
    <div class="rate-card">
      <div class="rate"><span class="rate-num">#{money(C["HOURLY_RATE"])}</span><span class="rate-label">per hour on site</span></div>
      <div class="rate"><span class="rate-num">#{money(C["MINIMUM"])}</span><span class="rate-label">minimum booking</span></div>
      <div class="rate"><span class="rate-num">#{money(C["FULL_DAY"])}</span><span class="rate-label">full day (up to #{C["FULL_DAY_HOURS"]} hours)</span></div>
      <p class="rate-note">One price for every service: weddings, prom photos, shoots, film and events. Delivery within #{C["RADIUS_MI"]} miles of #{C["CITY"]}, set-up and an on-site attendant are always included. <a href="/book/#pricing">See example totals →</a></p>
    </div>
  HTML
end

# Service cards: what each service is and includes. No prices (see rate_card_html).
# link: :page links each card to its service page; :book links to the booking form.
def package_cards_html(only = nil, link = :book)
  cards = PACKAGES.select { |p| only.nil? || only.include?(p["id"]) }.map do |p|
    lis = p["includes"].map { |i| "<li>#{h i}</li>" }.join
    btn = if link == :page
            %(<a class="btn btn-ghost" href="#{SERVICE_PAGES[p["id"]]}">See details</a>)
          else
            %(<a class="btn btn-ghost" href="/book/?package=#{p["id"]}#request">Check dates</a>)
          end
    <<~HTML
      <article class="card">
      <h3>#{h p["name"]}</h3>
      <p>#{h p["blurb"]}</p>
      <ul>#{lis}</ul>
      #{btn}
      </article>
    HTML
  end
  %(<div class="cards">#{cards.join}</div>)
end

def price_table_html
  # Example totals only; the rates themselves are shown once in rate_card_html.
  ex = (1..C["FULL_DAY_HOURS"]).map { |hr| [hr, price_for(hr)] }
  groups = ex.chunk_while { |a, b| a[1] == b[1] && [C["MINIMUM"], C["FULL_DAY"]].include?(a[1]) }.to_a
  ex_rows = groups.map do |g|
    first, last, pr = g.first[0], g.last[0], g.first[1]
    label = first == last ? "#{first} hour#{first == 1 ? "" : "s"}" : "#{first}–#{last} hours"
    note = pr == C["MINIMUM"] ? " (minimum)" : pr == C["FULL_DAY"] ? " (full day)" : ""
    "<tr><td>#{label}</td><td>#{money(pr)}#{note}</td></tr>"
  end.join
  %(<div class="table-wrap"><table class="simple"><thead><tr><th>Time on site</th><th>Total</th></tr></thead><tbody>#{ex_rows}</tbody></table></div>)
end

def book_widget_html(default)
  <<~HTML
    <aside class="book-card" aria-label="Check availability and price">
    <p class="from">#{money(C["HOURLY_RATE"])} <small>/ hour · #{money(C["MINIMUM"])} minimum · #{money(C["FULL_DAY"])} full day</small></p>
    <form data-quote novalidate>
      <label class="field"><span>Event type</span><select name="package" data-default="#{default}"></select></label>
      <label class="field"><span>Event date</span><input type="date" name="event_date" required></label>
      <p class="date-status" data-date-status aria-live="polite"></p>
      <div class="field-row">
        <label class="field"><span>Start time</span><input type="time" name="start_time" value="14:00" step="900"></label>
        <label class="field"><span>Hours</span><select name="hours"></select></label>
      </div>
      <div class="quote" data-quote-out aria-live="polite"></div>
      <button class="btn btn-block btn-lg" type="submit" data-go-book="/book/" style="margin-top:14px">Request to book</button>
      <p class="book-note">You won't be charged yet. We confirm within 24 hours.</p>
    </form>
    <ul class="trust">
      <li>Photo prop &amp; display only: the car stays parked</li>
      <li>Delivery &amp; set-up within #{C["RADIUS_MI"]} miles of #{C["CITY"]} included</li>
      <li>Our attendant stays with the car the whole time</li>
      <li>#{C["DEPOSIT_PCT"]}% deposit holds your date</li>
    </ul>
    <p class="small" style="text-align:center;margin:14px 0 0">Questions? Call or text <a href="tel:#{C["PHONE_E164"]}">#{C["PHONE"]}</a></p>
    </aside>
  HTML
end

def cta_html
  <<~HTML
    <section class="cta-band"><div class="container">
    <p class="eyebrow">One car. One booking per day.</p>
    <h2>Popular dates go months ahead — check yours now.</h2>
    <p class="muted">We take a single event per day, so your date is never squeezed between other bookings.</p>
    <div class="hero-actions"><a class="btn btn-lg" href="/book/#request">Check availability</a><a class="btn btn-ghost btn-lg" href="tel:#{C["PHONE_E164"]}">Call #{C["PHONE"]}</a></div>
    </div></section>
  HTML
end

ICONS = {
  "pin" => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M12 22s7-6.2 7-12a7 7 0 1 0-14 0c0 5.8 7 12 7 12Z"/><circle cx="12" cy="10" r="2.5"/></svg>',
  "user" => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><circle cx="12" cy="8" r="4"/><path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6"/></svg>',
  "cal" => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/></svg>',
  "star" => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="m12 3 2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9Z"/></svg>',
  "shield" => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M12 3 4 6v6c0 5 3.5 8 8 9 4.5-1 8-4 8-9V6Z"/><path d="m9 12 2 2 4-4"/></svg>',
  "camera" => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M4 8h3l2-3h6l2 3h3v11H4Z"/><circle cx="12" cy="13" r="3.5"/></svg>',
  "seat" => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M7 4v9h10M7 13l-1 7M17 13l1 7M7 9h7"/></svg>',
  "clock" => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/></svg>',
}

# ---------- page chrome ----------
def header_html(path)
  items = NAV.map do |label, href|
    cur = href == path ? ' aria-current="page"' : ""
    %(<li><a href="#{href}"#{cur}>#{label}</a></li>)
  end.join
  items += '<li><a class="btn" href="/book/#request">Book the Bentley</a></li>'
  <<~HTML
    <a class="skip" href="#main">Skip to content</a>
    <header class="site-header"><div class="container nav">
    <a class="brand" href="/" aria-label="#{C["BRAND"]} home">
    <img class="brand-mark" src="/favicon.svg" alt="" width="38" height="38">
    <span><span class="brand-name">#{C["BRAND"]}</span><span class="brand-sub">#{C["TAGLINE"]}</span></span></a>
    <button class="nav-toggle" aria-expanded="false" aria-controls="nav-links">Menu</button>
    <ul class="nav-links" id="nav-links">#{items}</ul>
    </div></header>
  HTML
end

def footer_html
  social = [["Instagram", C["INSTAGRAM"]], ["Facebook", C["FACEBOOK"]], ["Google reviews", C["GOOGLE_BUSINESS"]]]
           .reject { |_, u| u.empty? }.map { |n, u| %(<li><a href="#{u}" rel="noopener">#{n}</a></li>) }.join
  <<~HTML
    <footer class="site-footer"><div class="container">
    <div class="footer-grid">
    <div>
    <p class="brand-name" style="color:#f6f1e7">#{C["BRAND"]}</p>
    <p>A 1953 Bentley R-Type Standard Steel Saloon for hire as a photo prop and event display car for weddings, prom photos, photo and film shoots and events in Cleveland, Akron and Northeast Ohio. Based in #{C["CITY"]}, #{C["REGION"]}.</p>
    <p><a href="tel:#{C["PHONE_E164"]}">#{C["PHONE"]}</a><br><a href="mailto:#{C["EMAIL"]}">#{C["EMAIL"]}</a></p>
    </div>
    <div><h3>Services</h3><ul>
    <li><a href="/wedding-photo-car/">Wedding photo car</a></li>
    <li><a href="/prom-photo-car/">Prom &amp; homecoming photos</a></li>
    <li><a href="/photo-shoot-car-rental/">Photo, film &amp; commercial</a></li>
    <li><a href="/event-display-car/">Event display</a></li>
    </ul></div>
    <div><h3>Service area</h3><ul>
    <li><a href="/cleveland-classic-car-rental/">Cleveland</a></li>
    <li><a href="/akron-classic-car-rental/">Akron</a></li>
    <li><a href="/service-area/">All towns within #{C["RADIUS_MI"]} mi</a></li>
    </ul></div>
    <div><h3>Info</h3><ul>
    <li><a href="/the-car/">About the car</a></li>
    <li><a href="/book/">Pricing &amp; booking</a></li>
    <li><a href="/faq/">FAQ</a></li>
    #{social}
    </ul></div>
    </div>
    <div class="footer-bottom"><span>© #{Date.today.year} #{C["COMPANY"]}. All rights reserved.</span><span>Serving #{C["CITY"]}, Cleveland, Akron &amp; Northeast Ohio</span></div>
    </div></footer>
  HTML
end

# ---------- structured data (schema.org JSON-LD) ----------
def business_ld
  same = [C["INSTAGRAM"], C["FACEBOOK"], C["GOOGLE_BUSINESS"]].reject(&:empty?)
  d = {
    "@type" => "LocalBusiness",
    "@id" => C["SITE_URL"] + "/#business",
    "name" => C["BRAND"],
    "legalName" => C["COMPANY"],
    "description" => "1953 Bentley R-Type Standard Steel Saloon for hire as a parked photo prop, picture car and event display piece (no passenger rides or chauffeur service) for weddings, prom photos, photo and film shoots and events within #{C["RADIUS_MI"]} miles of #{C["CITY"]}, Ohio, including Cleveland and Akron.",
    "url" => C["SITE_URL"] + "/",
    "telephone" => C["PHONE_E164"],
    "email" => C["EMAIL"],
    "image" => C["SITE_URL"] + "/images/og-image.png",
    "logo" => C["SITE_URL"] + "/favicon.svg",
    "priceRange" => "#{money(C["HOURLY_RATE"])}/hr (#{money(C["MINIMUM"])} minimum, #{money(C["FULL_DAY"])} full day)",
    "address" => { "@type" => "PostalAddress", "addressLocality" => C["CITY"], "addressRegion" => C["REGION"],
                   "postalCode" => C["POSTAL"], "addressCountry" => "US" },
    "geo" => { "@type" => "GeoCoordinates", "latitude" => C["LAT"], "longitude" => C["LNG"] },
    "areaServed" => [
      { "@type" => "GeoCircle",
        "geoMidpoint" => { "@type" => "GeoCoordinates", "latitude" => C["LAT"], "longitude" => C["LNG"] },
        "geoRadius" => (C["RADIUS_MI"] * 1609.34).round.to_s },
    ] + TOWNS_IN.map { |n, *_| { "@type" => "City", "name" => "#{n}, OH" } },
    "hasOfferCatalog" => {
      "@type" => "OfferCatalog", "name" => "1953 Bentley photo prop & event display packages",
      "itemListElement" => PACKAGES.map { |p|
        { "@type" => "Offer", "name" => p["name"], "priceCurrency" => "USD",
          "priceSpecification" => [
            { "@type" => "UnitPriceSpecification", "price" => C["HOURLY_RATE"], "priceCurrency" => "USD", "unitCode" => "HUR", "unitText" => "hour" },
            { "@type" => "PriceSpecification", "name" => "Minimum booking", "minPrice" => C["MINIMUM"], "priceCurrency" => "USD" },
            { "@type" => "UnitPriceSpecification", "name" => "Full day (up to #{C["FULL_DAY_HOURS"]} hours)", "price" => C["FULL_DAY"], "priceCurrency" => "USD", "unitCode" => "DAY" },
          ],
          "description" => "#{p["blurb"]} #{rate_line}. Includes delivery within #{C["RADIUS_MI"]} miles of #{C["CITY"]}, set-up and an on-site attendant.",
          "url" => "#{C["SITE_URL"]}/book/?package=#{p["id"]}",
          "itemOffered" => { "@type" => "Service", "name" => "1953 Bentley prop car: #{p["name"]}" } }
      },
    },
    "knowsAbout" => ["Vintage car prop rental", "Classic car for wedding photos", "Picture car for film", "Event display car", "Classic Bentley"],
  }
  d["sameAs"] = same unless same.empty?
  d
end

def car_ld
  {
    "@type" => ["Car", "Product"],
    "@id" => C["SITE_URL"] + "/#car",
    "name" => "1953 Bentley R-Type Standard Steel Saloon",
    "brand" => { "@type" => "Brand", "name" => "Bentley" },
    "manufacturer" => { "@type" => "Organization", "name" => "Bentley Motors" },
    "model" => "R-Type Standard Steel Saloon",
    "vehicleModelDate" => "1953",
    "bodyType" => "Four-door saloon (sedan)",
    "color" => C["CAR_COLOR"],
    "numberOfDoors" => 4,
    "vehicleEngine" => { "@type" => "EngineSpecification", "name" => "4.6-litre (4,566 cc) inline six-cylinder, inlet-over-exhaust" },
    "image" => C["SITE_URL"] + "/images/og-image.png",
    "description" => "A 1953 Bentley R-Type Standard Steel Saloon available as a parked photo prop, picture car and event display piece in Cleveland, Akron and Northeast Ohio.",
    "offers" => { "@type" => "AggregateOffer", "lowPrice" => MIN_PRICE, "highPrice" => MAX_PRICE,
                  "priceCurrency" => "USD", "offerCount" => PACKAGES.size,
                  "seller" => { "@id" => C["SITE_URL"] + "/#business" } },
  }
end

def strip_tags(s)
  CGI.unescapeHTML(s.gsub(/<[^>]+>/, "")).gsub(/\s+/, " ").strip
end

def faq_ld(body)
  qa = body.scan(%r{<details class="faq"[^>]*>\s*<summary>(.*?)</summary>\s*<div class="answer">(.*?)</div>\s*</details>}m)
  return nil if qa.empty?
  { "@type" => "FAQPage", "mainEntity" => qa.map { |q, a|
    { "@type" => "Question", "name" => strip_tags(q),
      "acceptedAnswer" => { "@type" => "Answer", "text" => strip_tags(a) } }
  } }
end

def jsonld(meta, body, url)
  crumbs = [{ "@type" => "ListItem", "position" => 1, "name" => "Home", "item" => C["SITE_URL"] + "/" }]
  crumbs << { "@type" => "ListItem", "position" => 2, "name" => meta["crumb"], "item" => url } unless meta["path"] == "/"
  graph = [
    { "@type" => "WebSite", "@id" => C["SITE_URL"] + "/#website", "url" => C["SITE_URL"] + "/", "name" => C["BRAND"],
      "publisher" => { "@id" => C["SITE_URL"] + "/#business" } },
    business_ld,
    car_ld,
    { "@type" => "WebPage", "@id" => url + "#webpage", "url" => url, "name" => meta["title"],
      "description" => meta["description"], "isPartOf" => { "@id" => C["SITE_URL"] + "/#website" },
      "about" => { "@id" => C["SITE_URL"] + "/#car" }, "dateModified" => TODAY, "inLanguage" => "en-US" },
    { "@type" => "BreadcrumbList", "itemListElement" => crumbs },
  ]
  f = faq_ld(body)
  graph << f if f
  JSON.pretty_generate("@context" => "https://schema.org", "@graph" => graph).gsub("</", "<\\/")
end

def crumbs_html(meta)
  return "" if meta["path"] == "/" || meta["path"] == "/404"
  %(<nav class="crumbs container" aria-label="Breadcrumb"><ol><li><a href="/">Home</a></li><li aria-current="page">#{h meta["crumb"]}</li></ol></nav>)
end

def client_config
  JSON.generate(
    "packages" => PACKAGES.map { |p| p.select { |k, _| %w[id name].include?(k) } },
    "booked" => BOOKED_DATES, "depositPct" => C["DEPOSIT_PCT"], "balanceDays" => C["BALANCE_DAYS"],
    "minLeadDays" => C["MIN_LEAD_DAYS"], "hourly" => C["HOURLY_RATE"], "minimum" => C["MINIMUM"], "fullDay" => C["FULL_DAY"], "fullDayHours" => C["FULL_DAY_HOURS"], "defaultHours" => C["DEFAULT_HOURS"], "endpoint" => C["FORM_ENDPOINT"],
    "email" => C["EMAIL"], "phone" => C["PHONE"], "phoneE164" => C["PHONE_E164"], "radius" => C["RADIUS_MI"],
    "city" => C["CITY"], "base" => C["BASE_PATH"]
  )
end

require "digest"
# Short fingerprint of a static file. Changes whenever the file changes, so phones and
# browsers fetch the new version right away instead of using a cached copy.
def asset_version(rel)
  Digest::SHA256.file(File.join(SRC, "static", rel)).hexdigest[0, 10]
end

def page_html(meta, body)
  url = C["SITE_URL"] + (meta["path"] == "/404" ? "/404.html" : meta["path"])
  robots = meta["path"] == "/404" ? "noindex" : "index, follow, max-image-preview:large"
  mobile_bar = meta["mobile_bar"] ? %(<div class="mobile-bar"><div><strong>#{money(C["HOURLY_RATE"])}/hr</strong> <span class="small muted">#{money(C["MINIMUM"])} min</span></div><a class="btn" href="/book/#request">Check dates</a></div>) : ""
  <<~HTML
    <!doctype html>
    <html lang="en-US">
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
    <meta name="format-detection" content="telephone=no">
    <title>#{h meta["title"]}</title>
    <meta name="description" content="#{h meta["description"]}">
    <link rel="canonical" href="#{url}">
    <meta name="robots" content="#{robots}">
    <meta name="geo.region" content="US-OH">
    <meta name="geo.placename" content="#{C["CITY"]}, Ohio">
    <meta name="geo.position" content="#{C["LAT"]};#{C["LNG"]}">
    <meta name="ICBM" content="#{C["LAT"]}, #{C["LNG"]}">
    <meta property="og:type" content="website">
    <meta property="og:site_name" content="#{h C["BRAND"]}">
    <meta property="og:title" content="#{h meta["title"]}">
    <meta property="og:description" content="#{h meta["description"]}">
    <meta property="og:url" content="#{url}">
    <meta property="og:image" content="#{C["SITE_URL"]}/images/og-image.png">
    <meta property="og:image:width" content="1200">
    <meta property="og:image:height" content="630">
    <meta property="og:locale" content="en_US">
    <meta name="twitter:card" content="summary_large_image">
    <meta name="theme-color" content="#12302a">
    <link rel="icon" href="/favicon.svg" type="image/svg+xml">
    <link rel="icon" href="/images/icons/icon-192.png" type="image/png" sizes="192x192">
    <link rel="apple-touch-icon" href="/images/icons/apple-touch-icon.png">
    <link rel="manifest" href="/manifest.webmanifest">
    <meta name="apple-mobile-web-app-title" content="#{C["BRAND"]}">
    <link rel="alternate" type="text/plain" title="Plain-text summary for AI assistants" href="/llms.txt">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Cormorant+Garamond:wght@500;600;700&family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="/css/style.css?v=#{asset_version("css/style.css")}">
    <script type="application/ld+json">
    #{jsonld(meta, body, url)}
    </script>
    </head>
    <body#{meta["mobile_bar"] ? ' class="has-mobile-bar"' : ""}>
    #{header_html(meta["path"])}
    <main id="main">
    #{crumbs_html(meta)}
    #{body}
    </main>
    #{meta.fetch("cta", true) ? cta_html : ""}
    #{footer_html}
    #{mobile_bar}
    <script>window.MTB = #{client_config};</script>
    <script src="/js/main.js?v=#{asset_version("js/main.js")}" defer></script>
    </body>
    </html>
  HTML
end

def render_tokens(text)
  rep = {
    "{{TOWN_LIST}}" => town_list_html,
    "{{AREA_MAP}}" => area_map_svg,
    "{{PACKAGE_CARDS}}" => package_cards_html,
    "{{SERVICE_CARDS}}" => package_cards_html(%w[wedding prom photo event], :page),
    "{{RATE_CARD}}" => rate_card_html,
    "{{PRICE_TABLE}}" => price_table_html,
    "{{TOWN_COUNT}}" => TOWNS_IN.size.to_s,
    "{{MIN_PRICE}}" => money(MIN_PRICE),
    "{{HOURLY}}" => money(C["HOURLY_RATE"]),
    "{{MINIMUM}}" => money(C["MINIMUM"]),
    "{{FULL_DAY}}" => money(C["FULL_DAY"]),
    "{{FULL_DAY_HOURS}}" => C["FULL_DAY_HOURS"].to_s,
    "{{MIN_HOURS}}" => (C["MINIMUM"].to_f / C["HOURLY_RATE"]).then { |x| x == x.floor ? x.to_i.to_s : x.to_s.sub(".5", "½") },
    "{{RATE_LINE}}" => rate_line,
    "{{TODAY}}" => TODAY,
  }
  rep.each { |k, v| text = text.gsub(k) { v } }
  text = text.gsub(/\{\{BOOK_WIDGET(?::(\w+))?\}\}/) { book_widget_html($1 || "wedding") }
  text = text.gsub(/\{\{CARDS:([\w,]+)\}\}/) { package_cards_html($1.split(",")) }
  text = text.gsub(/\{\{ICON:(\w+)\}\}/) { ICONS.fetch($1, "") }
  PACKAGES.each do |p|
    id = p["id"].upcase
    text = text.gsub("{{#{id}_NAME}}", p["name"])
  end
  C.each { |k, v| text = text.gsub("{{#{k}}}") { v.to_s } }
  left = text.scan(/\{\{[A-Za-z_:,]+\}\}/).uniq
  abort "Unknown tokens: #{left.join(', ')}" unless left.empty?
  text
end

def llms_extra(pages)
  lines = ["", "## Pricing (USD; delivery within the service area, set-up and an on-site attendant included)", ""]
  lines << "- Hourly rate: #{money(C["HOURLY_RATE"])} per hour the car is on site"
  lines << "- Minimum booking: #{money(C["MINIMUM"])}"
  lines << "- Full day (up to #{C["FULL_DAY_HOURS"]} hours): #{money(C["FULL_DAY"])}"
  lines << "- The same rates apply to every service:"
  PACKAGES.each { |p| lines << "  - #{p["name"]}: #{p["blurb"]}" }
  lines << "" << "## Towns served (approx. straight-line miles from #{C["CITY"]}, OH)" << ""
  lines << TOWNS_IN.map { |n, _, _, d| "#{n} (~#{d.round} mi)" }.join(", ")
  lines << "" << "## Pages" << ""
  pages.reject { |p| p["path"] == "/404" }.each do |p|
    lines << "- [#{p["path"] == "/" ? "Home" : p["crumb"]}](#{C["SITE_URL"]}#{p["path"]}): #{p["description"]}"
  end
  lines << "" << "Last updated: #{TODAY}" << ""
  lines.join("\n")
end

# Prefix site-relative links ("/book/", "/css/…") with BASE_PATH so the site also works
# under a sub-folder such as https://USERNAME.github.io/REPO/. Full URLs are left alone.
def with_base_path(html)
  base = C["BASE_PATH"].to_s.chomp("/")
  return html if base.empty?
  html.gsub(/\b(href|src|action|data-go-book)="\/(?!\/)/) { %(#{$1}="#{base}/) }
end

def build
  FileUtils.rm_rf(OUT)
  FileUtils.cp_r(File.join(SRC, "static"), OUT)
  pages = []
  Dir.glob(File.join(SRC, "pages", "*.html")).sort.each do |f|
    raw = File.read(f, encoding: "utf-8")
    m = raw.match(/\A\s*<!--META\s*(\{.*?\})\s*-->/m)
    abort "#{File.basename(f)}: missing <!--META {...} --> header" unless m
    meta = JSON.parse(render_tokens(m[1]))
    body = render_tokens(raw[m.end(0)..-1])
    dest = if meta["path"] == "/" then File.join(OUT, "index.html")
           elsif meta["path"] == "/404" then File.join(OUT, "404.html")
           else File.join(OUT, meta["path"].gsub(%r{\A/|/\z}, ""), "index.html")
           end
    FileUtils.mkdir_p(File.dirname(dest))
    File.write(dest, with_base_path(page_html(meta, body)))
    pages << meta
    puts "  built #{meta["path"]}"
  end

  urls = pages.reject { |p| p["path"] == "/404" }.map do |p|
    "<url><loc>#{C["SITE_URL"]}#{p["path"]}</loc><lastmod>#{TODAY}</lastmod><priority>#{p.fetch("priority", "0.7")}</priority></url>"
  end.join("\n")
  File.write(File.join(OUT, "sitemap.xml"),
             %(<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n#{urls}\n</urlset>\n))

  bots = %w[GPTBot OAI-SearchBot ChatGPT-User ClaudeBot Claude-SearchBot Claude-User PerplexityBot Google-Extended Applebot-Extended]
  File.write(File.join(OUT, "robots.txt"),
             "# Search engines and AI assistants are welcome.\nUser-agent: *\nAllow: /\n\n" +
             bots.map { |b| "User-agent: #{b}\nAllow: /\n" }.join +
             "\nSitemap: #{C["SITE_URL"]}/sitemap.xml\n")

  # Web app manifest: Android "Add to Home screen" name, colours and icons
  base = C["BASE_PATH"].to_s.chomp("/")
  File.write(File.join(OUT, "manifest.webmanifest"), JSON.pretty_generate(
    "name" => "#{C["BRAND"]}: 1953 Bentley photo & event car", "short_name" => C["BRAND"],
    "start_url" => "#{base}/", "scope" => "#{base}/", "display" => "browser",
    "background_color" => "#fbf8f2", "theme_color" => "#12302a",
    "icons" => [
      { "src" => "#{base}/images/icons/icon-192.png", "sizes" => "192x192", "type" => "image/png" },
      { "src" => "#{base}/images/icons/icon-512.png", "sizes" => "512x512", "type" => "image/png" },
      { "src" => "#{base}/images/icons/icon-maskable-512.png", "sizes" => "512x512", "type" => "image/png", "purpose" => "maskable" },
    ]))
  File.write(File.join(OUT, "llms.txt"),
             render_tokens(File.read(File.join(SRC, "llms.txt"), encoding: "utf-8")) + llms_extra(pages))
  puts "Done: #{pages.size} pages -> #{OUT}"
end

build
