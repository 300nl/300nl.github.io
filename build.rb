#!/usr/bin/env ruby
# Northeast Ohio Studio Cars — static site builder.
#
#     ruby build.rb        -> writes the finished website into ./public
#
# Everything you normally change lives in section 1 below:
#   CONFIG    business details and default prices
#   CARS      one entry per car (add a car = add an entry + a photo folder)
#   PACKAGES  the services offered (weddings, prom photos, ...)
# Pushing to GitHub rebuilds and republishes the site automatically.
# Uses only the Ruby that comes with every Mac — nothing to install.
Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8
require "json"
require "cgi"
require "date"
require "digest"
require "fileutils"

# =====================================================================
# 1. BUSINESS SETTINGS
# =====================================================================
CONFIG = {
  "BRAND" => "Northeast Ohio Studio Cars",            # full name: page titles, Google, footer
  "BRAND_SHORT" => "NEO Studio Cars",                 # short name: header, phone home screen
  "COMPANY" => "Northeast Ohio Studio Cars",          # legal business name (copyright, Google)
  "TAGLINE" => "[[Classic car||Classic cars]] for photos &amp; events",
  "SITE_URL" => "https://www.neostudiocars.com",      # your web address (no trailing slash)
  # Leave "" when the site lives at the root of its address (a custom domain, or a username.github.io repo).
  # For a GitHub project address like https://USERNAME.github.io/REPO set this to "/REPO".
  "BASE_PATH" => "",
  "PHONE" => "(440) 665-2600",
  "PHONE_E164" => "+14406652600",
  "EMAIL" => "support@spectreind.com",
  "CITY" => "Solon",
  "REGION" => "OH",
  "POSTAL" => "44139",
  "LAT" => 41.3898,
  "LNG" => -81.4412,
  "RADIUS_MI" => 25,
  # Where booking requests go. Leave "" to open the visitor's email app instead.
  # Free option: create a form at https://formspree.io and paste its URL, e.g. "https://formspree.io/f/abcdwxyz"
  "FORM_ENDPOINT" => "https://formspree.io/f/xyewqynd",   # Formspree form "NEO Studio Cars bookings" -> support@spectreind.com
  "DEPOSIT_PCT" => 30,
  "BALANCE_DAYS" => 14,     # balance due this many days before the event
  "MIN_LEAD_DAYS" => 2,     # online requests must be at least this many days out
  # DEFAULT PRICING — used by every car unless that car sets its own "rates" below.
  "HOURLY_RATE" => 300,     # per hour the car is on site
  "MINIMUM" => 750,         # minimum charge for any booking
  "FULL_DAY" => 2000,       # flat full-day rate (caps the hourly total)
  "FULL_DAY_HOURS" => 8,    # how many hours a "full day" covers
  "DEFAULT_HOURS" => 3,     # hours pre-selected in the price calculator
  "DAY_START" => "07:00",   # earliest start time for any booking (24-hour clock)
  "DAY_END" => "20:00",     # bookings must finish by this time
  "INSTAGRAM" => "",        # optional: full profile URL
  "FACEBOOK" => "",         # optional: full page URL
  "GOOGLE_BUSINESS" => "",  # optional: Google Business Profile URL
}

# ---------------------------------------------------------------------
# CARS — one entry per car. To add a car:
#   1. Put its photos in  src/static/images/cars/<slug>/   (about 1600 px wide JPGs)
#   2. Copy the Bentley entry below, change the details, and list the photo files.
#   3. Optional: "rates" => { "HOURLY_RATE" => 350, "MINIMUM" => 900, "FULL_DAY" => 2400 }
#      to price this car differently from the defaults above.
#   4. Run  ruby build.rb  (or push to GitHub). The car gets its own page at /cars/<slug>/,
#      appears in every "Our cars" grid, in the booking form, in Google's data and in llms.txt.
# ---------------------------------------------------------------------
CARS = [
  {
    "slug" => "1953-bentley-r-type",
    "name" => "1953 Bentley R-Type",
    "full_name" => "1953 Bentley R-Type Standard Steel Saloon",
    "short" => "the Bentley",
    "year" => 1953, "make" => "Bentley", "model" => "R-Type Standard Steel Saloon",
    "body" => "Four-door saloon (sedan)", "doors" => 4,
    "engine" => "4.6-litre (4,566 cc) inline six-cylinder, inlet-over-exhaust",
    "color" => "Two-tone dark green and sage green, whitewall tyres",
    "era" => "1950s British luxury",
    "tagline" => "Post-war British luxury in two-tone green with whitewall tyres.",
    "summary" => "A hand-finished post-war Bentley built at Crewe, England, with sweeping wings, an upright chrome grille, and leather and walnut inside. It photographs beautifully in every season and gives any album an old-world, English-country feel.",
    "specs" => [
      ["Year", "1953"], ["Make / model", "Bentley R-Type"], ["Body", "Standard Steel Saloon, 4-door"],
      ["Built", "Crewe, England"], ["Engine", "4.6 L straight-six"], ["Era look", "1940s–1950s"],
      ["Colour", "Two-tone green, whitewalls"], ["Plate", "British-style \"TPG 43\""],
    ],
    "history_html" => <<~HTML,
      <p>The <strong>Bentley R-Type</strong> was built from 1952 to 1955 as the successor to the Bentley Mark VI. It was one of the first Bentleys offered with a factory-built body, the <strong>Standard Steel Saloon</strong>, with panels made by Pressed Steel and the car assembled and finished at Bentley's works in <strong>Crewe, England</strong>. Wealthier buyers could still order a chassis and have a coachbuilder craft a custom body, but the Standard Steel Saloon is the shape most people picture when they think of a 1950s Bentley.</p>
      <p>The R-Type's main change from the Mark VI was a longer, larger boot (trunk), which gave the car its more balanced, elegant tail. Around 2,300 Standard Steel Saloons were built, and far fewer survive today, especially in North America. This one is a 1953 example: the year of Queen Elizabeth II's coronation, when this style of British saloon was at its height.</p>
    HTML
    "photos" => [
      { "file" => "bentley-1.jpg", "alt" => "Bride and groom at dusk beside the two-tone green 1953 Bentley R-Type with whitewall tyres", "caption" => "1953 Bentley R-Type Standard Steel Saloon" },
      { "file" => "bentley-2.jpg", "alt" => "Bride holding her bouquet in the open rear door of the 1953 Bentley while the groom leans on the front wing", "caption" => "Wedding portraits" },
      { "file" => "bentley-3.jpg", "alt" => "Newlyweds sitting inside the Bentley on the leather rear seat", "caption" => "Sit-inside portraits", "pos" => "18% center" },
      { "file" => "bentley-4.jpg", "alt" => "Couple posing at the chrome Bentley radiator grille", "caption" => "The famous Bentley grille" },
      { "file" => "bentley-5.jpg", "alt" => "The 1953 Bentley parked on display in front of a historic stone building with arched windows", "caption" => "On display at a venue" },
      { "file" => "wedding-kiss.jpg", "alt" => "Bride and groom kissing beside the chrome grille and whitewall tyres of the 1953 Bentley", "caption" => "Grille & whitewalls" },
      { "file" => "evening-portrait.jpg", "alt" => "Evening wedding portrait with the two-tone green Bentley, autumn trees and a stormy sky", "caption" => "Evening portraits" },
      { "file" => "bouquet-door.jpg", "alt" => "Bride with her bouquet seated in the open rear door of the Bentley beside the groom", "caption" => "Rear-door portraits" },
      { "file" => "mirror.jpg", "alt" => "Couple reflected in the Bentley's rear-view mirror", "caption" => "Creative detail shots" },
    ],
    "card_photo" => "bentley-2.jpg",   # photo used on "Our cars" cards
    "booked" => [],                    # dates this car is already reserved, e.g. "2027-06-12"
    # "rates" => { "HOURLY_RATE" => 300, "MINIMUM" => 750, "FULL_DAY" => 2000 },
  },
]

# Services offered. Every car can be booked for every service.
# Cars are parked photo props / display pieces. They do not carry passengers.
PACKAGES = [
  { "id" => "wedding", "name" => "Wedding Photo Car",
    "blurb" => "A classic car parked and staged at your ceremony or reception venue as a backdrop for portraits and guest photos.",
    "includes" => ["Delivery & set-up at your venue", "Staged where your photographer wants it",
                   "Couple may sit inside for portraits", "Attendant on site the whole time"] },
  { "id" => "prom", "name" => "Prom & Homecoming Photos",
    "blurb" => "The centrepiece for your pre-dance photo session at a home, park or group meet-up.",
    "includes" => ["Delivery & set-up at the photo spot", "Group and couple photos with the car",
                   "Students may sit inside for photos", "Attendant on site the whole time", "Great for groups of any size"] },
  { "id" => "photo", "name" => "Photo & Video Shoot",
    "blurb" => "Engagement, senior, fashion, brand and social-media shoots with a true classic.",
    "includes" => ["Delivery & positioning on location", "Interior & exterior access for shots",
                   "Doors, boot and bonnet opened on request", "Attendant keeps it polished between setups", "Personal-use images included"] },
  { "id" => "film", "name" => "Film, TV & Commercial",
    "blurb" => "[[A period-correct picture car||Period-correct picture cars]] for film, TV, music videos and advertising.",
    "includes" => ["Delivery & positioning on set", "Attendant / car wrangler on set", "Period-accurate classic vehicles",
                   "Commercial usage by agreement", "Certificate of insurance on request"] },
  { "id" => "event", "name" => "Event Display",
    "blurb" => "A show-stopping display piece for galas, corporate events, grand openings, parties and celebrations.",
    "includes" => ["Delivery & set-up indoors or out", "Stanchions & rope on request", "Guests can take photos with the car",
                   "Attendant on site the whole time", "Branded signage by arrangement"] },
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
  ["[[The Car||Our Cars]]", "/cars/"],
  ["Weddings", "/wedding-photo-car/"],
  ["Prom Photos", "/prom-photo-car/"],
  ["Photo &amp; Film", "/photo-shoot-car-rental/"],
  ["Events", "/event-display-car/"],
  ["Service Area", "/service-area/"],
  ["FAQ", "/faq/"],
]

# Old addresses that should forward to a new page (keeps old links and Google results working).
REDIRECTS = {
  "/the-car/" => "/cars/1953-bentley-r-type/",
}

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

# ---------- cars & pricing ----------
RATE_KEYS = %w[HOURLY_RATE MINIMUM FULL_DAY FULL_DAY_HOURS].freeze

def rates_for(car = nil)
  base = RATE_KEYS.map { |k| [k, C[k]] }.to_h
  car && car["rates"] ? base.merge(car["rates"]) : base
end

def price_for(hours, car = nil)
  r = rates_for(car)
  [[hours * r["HOURLY_RATE"], r["MINIMUM"]].max, r["FULL_DAY"]].min
end

def rate_line(car = nil)
  r = rates_for(car)
  "#{money(r["HOURLY_RATE"])}/hour · #{money(r["MINIMUM"])} minimum · #{money(r["FULL_DAY"])} full day"
end

def min_hours_text(car = nil)
  r = rates_for(car)
  x = r["MINIMUM"].to_f / r["HOURLY_RATE"]
  x == x.floor ? x.to_i.to_s : x.round(1).to_s.sub(".5", "½")
end

# "07:00" -> "7am", "20:30" -> "8:30pm"
def clock(t)
  h, m = t.split(":").map(&:to_i)
  "#{(h + 11) % 12 + 1}#{m.zero? ? "" : format(":%02d", m)}#{h < 12 ? "am" : "pm"}"
end
def hours_window() "#{clock(C["DAY_START"])}–#{clock(C["DAY_END"])}" end
def car_url(car) "/cars/#{car["slug"]}/" end
def car_img(car, file) "/images/cars/#{car["slug"]}/#{file}" end
def all_same_rates?() CARS.map { |c| rates_for(c) }.uniq.size <= 1 end
LOWEST_HOURLY = CARS.map { |c| rates_for(c)["HOURLY_RATE"] }.min || C["HOURLY_RATE"]
LOWEST_MINIMUM = CARS.map { |c| rates_for(c)["MINIMUM"] }.min || C["MINIMUM"]
HIGHEST_FULL_DAY = CARS.map { |c| rates_for(c)["FULL_DAY"] }.max || C["FULL_DAY"]

def car_list_text
  names = CARS.map { |c| c["full_name"] }
  names.size == 1 ? names.first : names[0..-2].join(", ") + " and " + names.last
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

# Rate card. With a car: that car's rates. Without: the fleet rates ("from" when cars differ).
def rate_card_html(car = nil)
  r = rates_for(car)
  from = car.nil? && !all_same_rates?
  hourly = from ? LOWEST_HOURLY : r["HOURLY_RATE"]
  minimum = from ? LOWEST_MINIMUM : r["MINIMUM"]
  note = if car
           "Same price for every service with #{h car["short"]}: weddings, prom photos, shoots, film and events."
         elsif from
           "Prices vary by car; each car's page shows its exact rates. The same rates apply to every service."
         else
           "[[One price for every service||One price for every car and every service]]: weddings, prom photos, shoots, film and events."
         end
  <<~HTML
    <div class="rate-card">
      <div class="rate"><span class="rate-num">#{from ? "from " : ""}#{money(hourly)}</span><span class="rate-label">per hour on site</span></div>
      <div class="rate"><span class="rate-num">#{from ? "from " : ""}#{money(minimum)}</span><span class="rate-label">minimum booking</span></div>
      <div class="rate"><span class="rate-num">#{money(from ? HIGHEST_FULL_DAY : r["FULL_DAY"])}</span><span class="rate-label">full day (up to #{r["FULL_DAY_HOURS"]} hours)#{from ? ", max" : ""}</span></div>
      <p class="rate-note">#{note} Delivery within #{C["RADIUS_MI"]} miles of #{C["CITY"]}, set-up and an on-site attendant are always included. <a href="/book/#pricing">See example totals →</a></p>
    </div>
  HTML
end

# Service cards: what each service is and includes. No prices (see rate_card_html).
# link: :page links each card to its service page; :book links to the booking form.
def package_cards_html(only = nil, link = :book, car = nil)
  cards = PACKAGES.select { |p| only.nil? || only.include?(p["id"]) }.map do |p|
    lis = p["includes"].map { |i| "<li>#{h i}</li>" }.join
    q = car ? "car=#{car["slug"]}&amp;" : ""
    btn = if link == :page
            %(<a class="btn btn-ghost" href="#{SERVICE_PAGES[p["id"]]}">See details</a>)
          else
            %(<a class="btn btn-ghost" href="/book/?#{q}package=#{p["id"]}#request">Check dates</a>)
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

# Fleet grid: one card per car.
# Compact "featured car" strip for service and city pages: thumbnail, name, price, link.
# Lighter than the full car grid, which lives on the home page and /cars/.
def car_strip_html(package = nil)
  q = package ? "&amp;package=#{package}" : ""
  items = CARS.map do |car|
    r = rates_for(car)
    photo = car["photos"].find { |p| p["file"] == car["card_photo"] } || car["photos"].first
    <<~HTML
      <div class="car-strip-item">
        <a class="car-strip-img" href="#{car_url(car)}"><img src="#{car_img(car, photo["file"])}" alt="#{h photo["alt"]}" width="1200" height="800" loading="lazy" data-fallback></a>
        <div class="car-strip-text"><a class="car-strip-name" href="#{car_url(car)}">#{h car["name"]}</a><span>#{h car["era"]} · #{h car["tagline"]}</span></div>
        <a class="btn btn-ghost car-strip-btn" href="#{car_url(car)}">View car</a>
      </div>
    HTML
  end
  %(<section class="car-strip" aria-label="[[The car||Our cars]]"><h2>[[The car||Choose your car]]</h2>#{items.join}</section>)
end

def car_grid_html(package = nil)
  q = package ? "&amp;package=#{package}" : ""
  cards = CARS.map do |car|
    r = rates_for(car)
    photo = car["photos"].find { |p| p["file"] == car["card_photo"] } || car["photos"].first
    <<~HTML
      <article class="car-card">
        <a class="car-card-img" href="#{car_url(car)}"><img src="#{car_img(car, photo["file"])}" alt="#{h photo["alt"]}" width="1200" height="800" loading="lazy" data-fallback></a>
        <div class="car-card-body">
          <h3><a href="#{car_url(car)}">#{h car["name"]}</a></h3>
          <p class="muted small">#{h car["era"]} · #{h car["model"]}</p>
          <p>#{h car["tagline"]}</p>
          <p class="car-card-price"><strong>#{money(r["HOURLY_RATE"])}</strong>/hour · #{money(r["MINIMUM"])} minimum · #{money(r["FULL_DAY"])} full day</p>
          <div class="car-card-actions"><a class="btn" href="/book/?car=#{car["slug"]}#{q}#request">Check dates</a><a class="btn btn-ghost" href="#{car_url(car)}">View car</a></div>
        </div>
      </article>
    HTML
  end
  more = %(<article class="car-card car-card-soon"><div class="car-card-body"><h3>More classics coming</h3><p class="muted">We're planning to add more classics. Looking for a particular era or style? Call or text <a href="tel:#{C["PHONE_E164"]}">#{C["PHONE"]}</a> and we'll let you know when it arrives.</p></div></article>)
  %(<div class="car-grid">#{cards.join}#{CARS.size < 3 ? more : ""}</div>)
end

# Swipeable photo carousel with every photo in the car's list.
def carousel_html(car)
  photos = car["photos"]
  n = photos.size
  slides = photos.each_with_index.map do |p, i|
    lazy = i.zero? ? "" : %( loading="lazy")
    %(<figure class="carousel-slide" id="photo-#{i + 1}" role="group" aria-roledescription="slide" aria-label="#{i + 1} of #{n}: #{h p["caption"]}"><img src="#{car_img(car, p["file"])}" alt="#{h p["alt"]}" width="1200" height="800"#{lazy} data-fallback><figcaption>#{h p["caption"]}</figcaption></figure>)
  end.join
  dots = photos.each_index.map do |i|
    %(<button type="button" class="carousel-dot" data-dot="#{i}" aria-label="Show photo #{i + 1}"#{i.zero? ? ' aria-current="true"' : ""}></button>)
  end.join
  <<~HTML
    <div class="carousel" data-carousel role="region" aria-roledescription="carousel" aria-label="Photo gallery of the #{h car["name"]}">
      <div class="carousel-track" data-track tabindex="0">#{slides}</div>
      <button type="button" class="carousel-btn prev" data-prev aria-label="Previous photo"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/></svg></button>
      <button type="button" class="carousel-btn next" data-next aria-label="Next photo"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M9 5l7 7-7 7" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/></svg></button>
      <p class="carousel-count" aria-live="polite"><span data-current>1</span> / #{n}</p>
      <div class="carousel-dots">#{dots}</div>
    </div>
  HTML
end

def gallery_html(car)
  figs = car["photos"].first(5).each_with_index.map do |p, i|
    style = p["pos"] ? %( style="object-position:#{p["pos"]}") : ""
    lazy = i.zero? ? "" : %( loading="lazy")
    %(<figure><a href="#photo-#{i + 1}" data-slide-link="#{i}" aria-label="View photo #{i + 1} in the gallery"><img#{style} src="#{car_img(car, p["file"])}" alt="#{h p["alt"]}" width="1200" height="800"#{lazy} data-fallback></a><figcaption>#{h p["caption"]}</figcaption></figure>)
  end
  %(<div class="gallery" aria-label="Photos of the #{h car["name"]}">#{figs.join}</div>)
end

def specs_html(car)
  %(<dl class="specs">#{car["specs"].map { |k, v| "<div><dt>#{h k}</dt><dd>#{h v}</dd></div>" }.join}</dl>)
end

def price_table_html(car = nil)
  r = rates_for(car)
  ex = (1..r["FULL_DAY_HOURS"]).map { |hr| [hr, price_for(hr, car)] }
  groups = ex.chunk_while { |a, b| a[1] == b[1] && [r["MINIMUM"], r["FULL_DAY"]].include?(a[1]) }.to_a
  ex_rows = groups.map do |g|
    first, last, pr = g.first[0], g.last[0], g.first[1]
    label = first == last ? "#{first} hour#{first == 1 ? "" : "s"}" : "#{first}–#{last} hours"
    note = pr == r["MINIMUM"] ? " (minimum)" : pr == r["FULL_DAY"] ? " (full day)" : ""
    "<tr><td>#{label}</td><td>#{money(pr)}#{note}</td></tr>"
  end.join
  caption = all_same_rates? ? "" : %(<caption class="small muted" style="caption-side:bottom;text-align:left;padding-top:6px">Example totals at the default rate. Cars with their own rates show them on their page.</caption>)
  %(<div class="table-wrap"><table class="simple">#{caption}<thead><tr><th>Time on site</th><th>Total</th></tr></thead><tbody>#{ex_rows}</tbody></table></div>)
end

def car_options_html(selected = nil)
  CARS.map { |c| %(<option value="#{c["slug"]}"#{c == selected ? " selected" : ""}>#{h c["name"]}</option>) }.join
end

# Car chooser for forms. Several cars: a dropdown. One car: its name, plus a hidden field.
def car_field_html(required)
  if CARS.size == 1
    c = CARS.first
    %(<input type="hidden" name="car" value="#{c["slug"]}"><p class="field-static"><span>Car</span><a href="#{car_url(c)}">#{h c["name"]}</a></p>)
  else
    %(<label class="field"><span>Car#{required ? " *" : ""}</span><select name="car"#{required ? " required" : ""}>#{car_options_html(CARS.first)}</select></label>)
  end
end

# Price & availability box. On a car page it is fixed to that car; elsewhere visitors pick a car.
def book_widget_html(default_pkg, car = nil)
  r = rates_for(car || CARS.first)
  car_field = if car
                %(<input type="hidden" name="car" value="#{car["slug"]}">)
              else
                car_field_html(false)
              end
  head = car ? %(<p class="book-car">#{h car["name"]}</p>) : ""
  <<~HTML
    <aside class="book-card" aria-label="Check availability and price">
    #{head}<p class="from">#{money(r["HOURLY_RATE"])} <small>/ hour · #{money(r["MINIMUM"])} minimum · #{money(r["FULL_DAY"])} full day</small></p>
    <form data-quote novalidate>
      #{car_field}
      <label class="field"><span>Event type</span><select name="package" data-default="#{default_pkg}"></select></label>
      <label class="field"><span>Event date</span><input type="date" name="event_date" required></label>
      <p class="date-status" data-date-status aria-live="polite"></p>
      <div class="field-row">
        <label class="field"><span>Start (#{hours_window})</span><input type="time" name="start_time" value="14:00" step="900" min="#{C["DAY_START"]}" max="#{C["DAY_END"]}"></label>
        <label class="field"><span>Hours</span><select name="hours"></select></label>
      </div>
      <div class="quote" data-quote-out aria-live="polite"></div>
      <button class="btn btn-block btn-lg" type="submit" data-go-book="/book/" style="margin-top:14px">Request to book</button>
      <p class="book-note">You won't be charged yet. We confirm within 24 hours.</p>
    </form>
    <ul class="trust">
      <li>Photo prop &amp; display only: the car stays parked</li>
      <li>#{C["DEPOSIT_PCT"]}% deposit holds your date</li>
    </ul>
    <p class="small" style="text-align:center;margin:14px 0 0">Questions? Call or text <a href="tel:#{C["PHONE_E164"]}">#{C["PHONE"]}</a></p>
    </aside>
  HTML
end

def cta_html
  <<~HTML
    <section class="cta-band"><div class="container">
    <p class="eyebrow">[[One booking per day||Each car takes one booking per day]]</p>
    <h2>Popular dates go months ahead — check yours now.</h2>
    <p class="muted">[[We take a single event per day||Every car is booked for a single event per day]], so your date is never squeezed between other bookings.</p>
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
  "car" => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M3 16v-3l2-5h14l2 5v3"/><path d="M3 16h18"/><circle cx="7" cy="17" r="2"/><circle cx="17" cy="17" r="2"/></svg>',
}

# ---------- page chrome ----------
def header_html(path)
  items = NAV.map do |label, href|
    cur = (href == path || (href == "/cars/" && path.start_with?("/cars/"))) ? ' aria-current="page"' : ""
    href = car_url(CARS.first) if href == "/cars/" && CARS.size == 1
    %(<li><a href="#{href}"#{cur}>#{label}</a></li>)
  end.join
  items += '<li><a class="btn" href="/book/#request">Check availability</a></li>'
  <<~HTML
    <a class="skip" href="#main">Skip to content</a>
    <header class="site-header"><div class="container nav">
    <a class="brand" href="/" aria-label="#{C["BRAND"]} home">
    <img class="brand-mark" src="/favicon.svg" alt="" width="38" height="38">
    <span><span class="brand-name">#{C["BRAND_SHORT"]}</span><span class="brand-sub">#{C["TAGLINE"]}</span></span></a>
    <button class="nav-toggle" aria-expanded="false" aria-controls="nav-links">Menu</button>
    <ul class="nav-links" id="nav-links">#{items}</ul>
    </div></header>
  HTML
end

def footer_html
  social = [["Instagram", C["INSTAGRAM"]], ["Facebook", C["FACEBOOK"]], ["Google reviews", C["GOOGLE_BUSINESS"]]]
           .reject { |_, u| u.empty? }.map { |n, u| %(<li><a href="#{u}" rel="noopener">#{n}</a></li>) }.join
  cars = CARS.map { |c| %(<li><a href="#{car_url(c)}">#{h c["name"]}</a></li>) }.join
  <<~HTML
    <footer class="site-footer"><div class="container">
    <div class="footer-grid">
    <div>
    <p class="brand-name" style="color:#f6f1e7">#{C["BRAND"]}</p>
    <p>[[A classic car for hire as a photo prop and event display piece||Classic and vintage cars for hire as photo props and event display pieces]] for weddings, prom photos, photo and film shoots and events in Cleveland, Akron and Northeast Ohio. Based in #{C["CITY"]}, #{C["REGION"]}.#{C["COMPANY"] == C["BRAND"] ? "" : " Operated by #{C["COMPANY"]}."}</p>
    <p>Call or text <a href="tel:#{C["PHONE_E164"]}">#{C["PHONE"]}</a><br><a href="/book/#request">Send a booking request</a></p>
    </div>
    <div><h3>[[Our car||Our cars]]</h3><ul>
    #{cars}
    [[||<li><a href="/cars/">See all cars</a></li>]]
    </ul><h3 style="margin-top:18px">Services</h3><ul>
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
def price_spec(car = nil)
  r = rates_for(car)
  [
    { "@type" => "UnitPriceSpecification", "price" => r["HOURLY_RATE"], "priceCurrency" => "USD", "unitCode" => "HUR", "unitText" => "hour" },
    { "@type" => "PriceSpecification", "name" => "Minimum booking", "minPrice" => r["MINIMUM"], "priceCurrency" => "USD" },
    { "@type" => "UnitPriceSpecification", "name" => "Full day (up to #{r["FULL_DAY_HOURS"]} hours)", "price" => r["FULL_DAY"], "priceCurrency" => "USD", "unitCode" => "DAY" },
  ]
end

def business_ld
  same = [C["INSTAGRAM"], C["FACEBOOK"], C["GOOGLE_BUSINESS"]].reject(&:empty?)
  d = {
    "@type" => "LocalBusiness",
    "@id" => C["SITE_URL"] + "/#business",
    "name" => C["BRAND"],
    "alternateName" => [C["BRAND_SHORT"], C["COMPANY"]].uniq - [C["BRAND"]],
    "legalName" => C["COMPANY"],
    "description" => "Classic car rental in Northeast Ohio: [[a vintage car for hire as a parked photo prop, picture car and event display piece||vintage cars for hire as parked photo props, picture cars and event display pieces]] (no passenger rides or chauffeur service) for weddings, prom photos, photo and film shoots and events within #{C["RADIUS_MI"]} miles of #{C["CITY"]}, Ohio, including Cleveland and Akron. [[Current car||Current fleet]]: #{car_list_text}.",
    "url" => C["SITE_URL"] + "/",
    "telephone" => C["PHONE_E164"],
    "image" => C["SITE_URL"] + "/images/og-image.png",
    "logo" => C["SITE_URL"] + "/images/icons/icon-512.png",
    "priceRange" => "#{money(LOWEST_HOURLY)}/hr (#{money(LOWEST_MINIMUM)} minimum, #{money(HIGHEST_FULL_DAY)} full day)",
    "address" => { "@type" => "PostalAddress", "addressLocality" => C["CITY"], "addressRegion" => C["REGION"],
                   "postalCode" => C["POSTAL"], "addressCountry" => "US" },
    "geo" => { "@type" => "GeoCoordinates", "latitude" => C["LAT"], "longitude" => C["LNG"] },
    "areaServed" => [
      { "@type" => "GeoCircle",
        "geoMidpoint" => { "@type" => "GeoCoordinates", "latitude" => C["LAT"], "longitude" => C["LNG"] },
        "geoRadius" => (C["RADIUS_MI"] * 1609.34).round.to_s },
    ] + TOWNS_IN.map { |n, *_| { "@type" => "City", "name" => "#{n}, OH" } },
    "hasOfferCatalog" => {
      "@type" => "OfferCatalog", "name" => "Classic car photo prop & event display rental",
      "itemListElement" => CARS.map { |car|
        { "@type" => "Offer", "name" => "#{car["name"]} rental", "priceCurrency" => "USD",
          "priceSpecification" => price_spec(car),
          "description" => "#{car["full_name"]} for #{PACKAGES.map { |p| p["name"].downcase }.join(", ")}. #{rate_line(car)}. Includes delivery within #{C["RADIUS_MI"]} miles of #{C["CITY"]}, set-up and an on-site attendant.",
          "url" => C["SITE_URL"] + car_url(car),
          "itemOffered" => { "@id" => C["SITE_URL"] + car_url(car) + "#car" } }
      },
    },
    "knowsAbout" => ["Classic car rental", "Vintage car prop rental", "Classic car for wedding photos", "Picture cars for film", "Event display cars"],
  }
  d["sameAs"] = same unless same.empty?
  d
end

def car_ld(car)
  {
    "@type" => ["Car", "Product"],
    "@id" => C["SITE_URL"] + car_url(car) + "#car",
    "name" => car["full_name"],
    "url" => C["SITE_URL"] + car_url(car),
    "brand" => { "@type" => "Brand", "name" => car["make"] },
    "model" => car["model"],
    "vehicleModelDate" => car["year"].to_s,
    "bodyType" => car["body"],
    "color" => car["color"],
    "numberOfDoors" => car["doors"],
    "vehicleEngine" => { "@type" => "EngineSpecification", "name" => car["engine"] },
    "image" => car["photos"].first(3).map { |p| C["SITE_URL"] + car_img(car, p["file"]) },
    "description" => "#{car["full_name"]} available as a parked photo prop, picture car and event display piece in Cleveland, Akron and Northeast Ohio. #{car["summary"]}",
    "offers" => { "@type" => "Offer", "price" => rates_for(car)["HOURLY_RATE"], "priceCurrency" => "USD", "priceSpecification" => price_spec(car),
                  "availability" => "https://schema.org/InStock", "url" => "#{C["SITE_URL"]}/book/?car=#{car["slug"]}",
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

# Service pages -> which services they describe (adds schema.org Service entries for Google & AI).
SERVICE_SCHEMA = {
  "/wedding-photo-car/" => %w[wedding], "/prom-photo-car/" => %w[prom],
  "/photo-shoot-car-rental/" => %w[photo film], "/event-display-car/" => %w[event],
}
def service_ld(pkg, url)
  {
    "@type" => "Service",
    "@id" => "#{url}#service-#{pkg["id"]}",
    "name" => "#{pkg["name"]} rental in Northeast Ohio",
    "serviceType" => pkg["name"],
    "description" => "#{pkg["blurb"]} Includes: #{pkg["includes"].join(", ")}. Parked photo prop and display only; no rides or chauffeur service.",
    "provider" => { "@id" => C["SITE_URL"] + "/#business" },
    "areaServed" => [{ "@type" => "City", "name" => "Cleveland, OH" }, { "@type" => "City", "name" => "Akron, OH" },
                     { "@type" => "City", "name" => "#{C["CITY"]}, OH" }, { "@type" => "State", "name" => "Ohio" }],
    "offers" => { "@type" => "Offer", "price" => LOWEST_HOURLY, "priceCurrency" => "USD", "priceSpecification" => price_spec(CARS.first), "url" => "#{C["SITE_URL"]}/book/?package=#{pkg["id"]}" },
    "url" => url,
  }
end

def jsonld(meta, body, url, car = nil)
  crumbs = [{ "@type" => "ListItem", "position" => 1, "name" => "Home", "item" => C["SITE_URL"] + "/" }]
  if car
    crumbs << { "@type" => "ListItem", "position" => 2, "name" => "Our cars", "item" => C["SITE_URL"] + "/cars/" }
    crumbs << { "@type" => "ListItem", "position" => 3, "name" => car["name"], "item" => url }
  elsif meta["path"] != "/"
    crumbs << { "@type" => "ListItem", "position" => 2, "name" => meta["crumb"], "item" => url }
  end
  about = car ? { "@id" => C["SITE_URL"] + car_url(car) + "#car" } : { "@id" => C["SITE_URL"] + "/#business" }
  graph = [
    { "@type" => "WebSite", "@id" => C["SITE_URL"] + "/#website", "url" => C["SITE_URL"] + "/", "name" => C["BRAND"],
      "alternateName" => C["BRAND_SHORT"], "publisher" => { "@id" => C["SITE_URL"] + "/#business" } },
    business_ld,
  ] + (car ? [car_ld(car)] : CARS.map { |c| car_ld(c) }) + [
    { "@type" => "WebPage", "@id" => url + "#webpage", "url" => url, "name" => meta["title"],
      "description" => meta["description"], "isPartOf" => { "@id" => C["SITE_URL"] + "/#website" },
      "about" => about, "dateModified" => TODAY, "inLanguage" => "en-US" },
    { "@type" => "BreadcrumbList", "itemListElement" => crumbs },
  ]
  if meta["path"] == "/cars/" || meta["path"] == "/"
    graph << { "@type" => "ItemList", "name" => "Our classic cars",
               "itemListElement" => CARS.each_with_index.map { |c, i| { "@type" => "ListItem", "position" => i + 1, "url" => C["SITE_URL"] + car_url(c), "name" => c["full_name"] } } }
  end
  (SERVICE_SCHEMA[meta["path"]] || []).each do |id|
    pkg = PACKAGES.find { |p| p["id"] == id }
    graph << service_ld(pkg, url) if pkg
  end
  f = faq_ld(body)
  graph << f if f
  JSON.pretty_generate("@context" => "https://schema.org", "@graph" => graph).gsub("</", "<\\/")
end

def crumbs_html(meta, car = nil)
  return "" if meta["path"] == "/" || meta["path"] == "/404"
  if car
    return %(<nav class="crumbs container" aria-label="Breadcrumb"><ol><li><a href="/">Home</a></li><li><a href="/cars/">[[Our car||Our cars]]</a></li><li aria-current="page">#{h car["name"]}</li></ol></nav>)
  end
  %(<nav class="crumbs container" aria-label="Breadcrumb"><ol><li><a href="/">Home</a></li><li aria-current="page">#{h meta["crumb"]}</li></ol></nav>)
end

def client_config
  JSON.generate(
    "packages" => PACKAGES.map { |p| p.select { |k, _| %w[id name].include?(k) } },
    "cars" => CARS.map { |c|
      r = rates_for(c)
      { "slug" => c["slug"], "name" => c["name"], "hourly" => r["HOURLY_RATE"], "minimum" => r["MINIMUM"],
        "fullDay" => r["FULL_DAY"], "fullDayHours" => r["FULL_DAY_HOURS"], "booked" => c["booked"] || [] }
    },
    "depositPct" => C["DEPOSIT_PCT"], "balanceDays" => C["BALANCE_DAYS"], "minLeadDays" => C["MIN_LEAD_DAYS"],
    "defaultHours" => C["DEFAULT_HOURS"], "dayStart" => C["DAY_START"], "dayEnd" => C["DAY_END"], "endpoint" => C["FORM_ENDPOINT"],
    "emailUser" => (C["FORM_ENDPOINT"].empty? ? C["EMAIL"].split("@")[0].reverse : ""), "emailDomain" => (C["FORM_ENDPOINT"].empty? ? C["EMAIL"].split("@")[1].reverse : ""), "phone" => C["PHONE"], "phoneE164" => C["PHONE_E164"], "radius" => C["RADIUS_MI"],
    "city" => C["CITY"], "base" => C["BASE_PATH"]
  )
end

# Short fingerprint of a static file. Changes whenever the file changes, so phones and
# browsers fetch the new version right away instead of using a cached copy.
def asset_version(rel)
  Digest::SHA256.file(File.join(SRC, "static", rel)).hexdigest[0, 10]
end

def page_html(meta, body, car = nil)
  url = C["SITE_URL"] + (meta["path"] == "/404" ? "/404.html" : meta["path"])
  robots = meta["path"] == "/404" ? "noindex" : "index, follow, max-image-preview:large"
  og_img = car ? C["SITE_URL"] + car_img(car, car["photos"].first["file"]) : C["SITE_URL"] + "/images/og-image.png"
  mobile_bar = ""
  if meta["mobile_bar"]
    r = rates_for(car)
    from = car.nil? && !all_same_rates? ? "from " : ""
    href = car ? "/book/?car=#{car["slug"]}#request" : "/book/#request"
    mobile_bar = %(<div class="mobile-bar"><div><strong>#{from}#{money(car ? r["HOURLY_RATE"] : LOWEST_HOURLY)}/hr</strong> <span class="small muted">#{money(car ? r["MINIMUM"] : LOWEST_MINIMUM)} min</span></div><a class="btn" href="#{href}">Check dates</a></div>)
  end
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
    <meta property="og:image" content="#{og_img}">
    #{car ? "" : %(<meta property="og:image:width" content="1200">\n<meta property="og:image:height" content="630">)}
    <meta property="og:locale" content="en_US">
    <meta name="twitter:card" content="summary_large_image">
    <meta name="theme-color" content="#12302a">
    <link rel="icon" href="/favicon.svg" type="image/svg+xml">
    <link rel="icon" href="/images/icons/icon-192.png" type="image/png" sizes="192x192">
    <link rel="apple-touch-icon" href="/images/icons/apple-touch-icon.png">
    <link rel="manifest" href="/manifest.webmanifest">
    <meta name="apple-mobile-web-app-title" content="#{h C["BRAND_SHORT"]}">
    <link rel="alternate" type="text/plain" title="Plain-text summary for AI assistants" href="/llms.txt">
    <link rel="alternate" type="text/plain" title="Full site text for AI assistants" href="/llms-full.txt">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Cormorant+Garamond:wght@500;600;700&family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="/css/style.css?v=#{asset_version("css/style.css")}">
    <script type="application/ld+json">
    #{jsonld(meta, body, url, car)}
    </script>
    </head>
    <body#{meta["mobile_bar"] ? ' class="has-mobile-bar"' : ""}>
    #{header_html(meta["path"])}
    <main id="main">
    #{crumbs_html(meta, car)}
    #{body}
    </main>
    #{meta.fetch("cta", true) && !body.include?('class="book-card"') ? cta_html : ""}
    #{footer_html}
    #{mobile_bar}
    <script>window.MTB = #{client_config};</script>
    <script src="/js/main.js?v=#{asset_version("js/main.js")}" defer></script>
    </body>
    </html>
  HTML
end

def redirect_html(to)
  url = C["SITE_URL"] + to
  <<~HTML
    <!doctype html>
    <html lang="en-US"><head><meta charset="utf-8">
    <title>Moved | #{h C["BRAND"]}</title>
    <meta name="robots" content="noindex">
    <link rel="canonical" href="#{url}">
    <meta http-equiv="refresh" content="0; url=#{to}">
    <script>location.replace(#{to.to_json} + location.search + location.hash);</script>
    </head><body><p>This page has moved to <a href="#{to}">#{url}</a>.</p></body></html>
  HTML
end

# Tokens that only exist on a car page: {{CAR_NAME}}, {{CAR_GALLERY}}, ...
def render_car_tokens(text, car)
  r = rates_for(car)
  photo = ->(file) { car_img(car, file) }
  rep = {
    "{{CAR_NAME}}" => h(car["name"]), "{{CAR_FULL_NAME}}" => h(car["full_name"]), "{{CAR_SHORT}}" => h(car["short"]), "{{CAR_SHORT_CAP}}" => h(car["short"].sub(/\A./) { |ch| ch.upcase }),
    "{{CAR_SLUG}}" => car["slug"], "{{CAR_URL}}" => car_url(car), "{{CAR_MAKE}}" => h(car["make"]),
    "{{CAR_TAGLINE}}" => h(car["tagline"]), "{{CAR_SUMMARY}}" => h(car["summary"]), "{{CAR_ERA}}" => h(car["era"]),
    "{{CAR_COLOR}}" => h(car["color"]), "{{CAR_GALLERY}}" => gallery_html(car), "{{CAR_CAROUSEL}}" => carousel_html(car), "{{CAR_SPECS}}" => specs_html(car),
    "{{CAR_HISTORY}}" => car["history_html"].to_s, "{{CAR_RATE_CARD}}" => rate_card_html(car),
    "{{CAR_PRICE_TABLE}}" => price_table_html(car), "{{CAR_BOOK_WIDGET}}" => book_widget_html("wedding", car),
    "{{CAR_SERVICE_CARDS}}" => package_cards_html(%w[wedding prom photo event], :book, car),
    "{{CAR_HOURLY}}" => money(r["HOURLY_RATE"]), "{{CAR_MINIMUM}}" => money(r["MINIMUM"]),
    "{{CAR_FULL_DAY}}" => money(r["FULL_DAY"]), "{{CAR_FULL_DAY_HOURS}}" => r["FULL_DAY_HOURS"].to_s,
    "{{CAR_MIN_HOURS}}" => min_hours_text(car), "{{CAR_PHOTO_COUNT}}" => car["photos"].size.to_s,
  }
  rep.each { |k, v| text = text.gsub(k) { v } }
  text.gsub(/\{\{CAR_PHOTO:([\w.\-]+)\}\}/) { photo.call($1) }
end

def render_tokens(text)
  rep = {
    "{{TOWN_LIST}}" => town_list_html,
    "{{AREA_MAP}}" => area_map_svg,
    "{{PACKAGE_CARDS}}" => package_cards_html,
    "{{SERVICE_CARDS}}" => package_cards_html(%w[wedding prom photo event], :page),
    "{{RATE_CARD}}" => rate_card_html,
    "{{PRICE_TABLE}}" => price_table_html,
    "{{CAR_GRID}}" => car_grid_html,
    "{{CAR_STRIP}}" => car_strip_html,
    "{{CAR_OPTIONS}}" => car_options_html(CARS.first),
    "{{CAR_FIELD}}" => car_field_html(true),
    "{{CAR_COUNT}}" => CARS.size.to_s,
    "{{CAR_LIST}}" => h(car_list_text),
    "{{TOWN_COUNT}}" => TOWNS_IN.size.to_s,
    "{{HOURLY}}" => (all_same_rates? ? "" : "from ") + money(LOWEST_HOURLY),
    "{{MINIMUM}}" => (all_same_rates? ? "" : "from ") + money(LOWEST_MINIMUM),
    "{{FULL_DAY}}" => money(HIGHEST_FULL_DAY),
    "{{FULL_DAY_HOURS}}" => C["FULL_DAY_HOURS"].to_s,
    "{{MIN_HOURS}}" => min_hours_text,
    "{{TODAY}}" => TODAY,
    "{{HOURS_WINDOW}}" => hours_window,
    "{{HOURS_WINDOW_START}}" => clock(C["DAY_START"]),
    "{{HOURS_WINDOW_END}}" => clock(C["DAY_END"]),
    "{{DAY_START}}" => C["DAY_START"],
    "{{DAY_END}}" => C["DAY_END"],
  }
  rep.each { |k, v| text = text.gsub(k) { v } }
  text = text.gsub(/\{\{BOOK_WIDGET(?::(\w+))?\}\}/) { book_widget_html($1 || "wedding") }
  text = text.gsub(/\{\{CAR_GRID:(\w+)\}\}/) { car_grid_html($1) }
  text = text.gsub(/\{\{CAR_STRIP:(\w+)\}\}/) { car_strip_html($1) }
  text = text.gsub(/\{\{CARDS:([\w,]+)\}\}/) { package_cards_html($1.split(",")) }
  text = text.gsub(/\{\{ICON:(\w+)\}\}/) { ICONS.fetch($1, "") }
  C.each { |k, v| text = text.gsub("{{#{k}}}") { v.to_s } }
  left = text.scan(/\{\{[A-Za-z_:,.\-]+\}\}/).uniq
  abort "Unknown tokens: #{left.join(', ')}" unless left.empty?
  text
end

def llms_extra(pages)
  lines = ["", "[[## Car||## Cars]]", ""]
  CARS.each do |c|
    lines << "- [#{c["full_name"]}](#{C["SITE_URL"]}#{car_url(c)}): #{c["tagline"]} #{rate_line(c)}."
  end
  lines << "" << "## Pricing (USD; delivery within the service area, set-up and an on-site attendant included)" << ""
  lines << "- Default: #{money(C["HOURLY_RATE"])} per hour on site, #{money(C["MINIMUM"])} minimum, #{money(C["FULL_DAY"])} full day (up to #{C["FULL_DAY_HOURS"]} hours)"
  lines << "- [[The car's page lists its exact rates||Each car's page lists its exact rates]]. The same rates apply to every service:"
  PACKAGES.each { |p| lines << "  - #{p["name"]}: #{p["blurb"]}" }
  lines << "" << "## Towns served (approx. straight-line miles from #{C["CITY"]}, OH)" << ""
  lines << TOWNS_IN.map { |n, _, _, d| "#{n} (~#{d.round} mi)" }.join(", ")
  lines << "" << "## Pages" << ""
  pages.reject { |p| p["path"] == "/404" }.each do |p|
    lines << "- [#{p["path"] == "/" ? "Home" : p["crumb"]}](#{C["SITE_URL"]}#{p["path"]}): #{p["description"]}"
  end
  lines << "" << "Full text of every page: #{C["SITE_URL"]}/llms-full.txt" << "Last updated: #{TODAY}" << ""
  lines.join("\n")
end

# Prefix site-relative links ("/book/", "/css/…") with BASE_PATH so the site also works
# under a sub-folder such as https://USERNAME.github.io/REPO/. Full URLs are left alone.
def with_base_path(html)
  base = C["BASE_PATH"].to_s.chomp("/")
  return html if base.empty?
  html.gsub(/\b(href|src|action|data-go-book)="\/(?!\/)/) { %(#{$1}="#{base}/) }
      .gsub(/\bsrcset="([^"]+)"/) { %(srcset="#{$1.gsub(%r{(\A|, )/}) { "#{$1}#{base}/" }}") }
      .gsub(/url=\/(?!\/)/) { "url=#{base}/" }
      .gsub(/location\.replace\("\/(?!\/)/) { "location.replace(\"#{base}/" }
end

def parse_page(raw, name)
  m = raw.match(/\A\s*<!--META\s*(\{.*?\})\s*-->/m)
  abort "#{name}: missing <!--META {...} --> header" unless m
  [m[1], raw[m.end(0)..-1]]
end

# Wording switch: write "[[one car text||several cars text]]" anywhere (pages, template,
# CONFIG, this file). While CARS has one entry the first part is used; add a second car and
# every switch flips to the second part automatically.
def one_or_many(text)
  text.gsub(/\[\[(.*?)\|\|(.*?)\]\]/m) { CARS.size == 1 ? $1 : $2 }
end

# ---------- images: real sizes, phone-sized copies, priority loading ----------
# Reads a JPEG's pixel size from its header (no extra tools needed).
def jpeg_size(path)
  File.open(path, "rb") do |io|
    return nil unless io.read(2) == "\xFF\xD8".b
    loop do
      marker = io.read(2) or return nil
      break if marker.getbyte(0) != 0xFF
      code = marker.getbyte(1)
      len = io.read(2).unpack1("n")
      if (0xC0..0xCF).cover?(code) && ![0xC4, 0xC8, 0xCC].include?(code)
        io.read(1)
        h, w = io.read(4).unpack("nn")
        return [w, h]
      end
      io.seek(len - 2, IO::SEEK_CUR)
    end
  end
  nil
end

IMG_SIZES = "(max-width: 760px) 100vw, 720px"

# For every car photo on a page: set its true width/height (stops the layout jumping while
# it loads) and, when a "-800" copy exists, let phones download that smaller file.
# The first photo on each page loads first (it's what visitors see straight away).
def responsive_images(html)
  first = true
  html.gsub(%r{<img\b[^>]*\bsrc="(/images/cars/[^"]+?)(\.jpg)"[^>]*>}) do |tag|
    base, ext = $1, $2
    orig = File.join(SRC, "static", base + ext)
    small = File.join(SRC, "static", base + "-800" + ext)
    t = tag.dup
    if (wh = (File.exist?(orig) && jpeg_size(orig)))
      t = t.sub(/\bwidth="\d+"/, %(width="#{wh[0]}")).sub(/\bheight="\d+"/, %(height="#{wh[1]}"))
      if File.exist?(small)
        t = t.sub(/<img\b/, %(<img srcset="#{base}-800#{ext} 800w, #{base}#{ext} #{wh[0]}w" sizes="#{IMG_SIZES}"))
      end
    end
    if first && html.index(tag) > (html.index("<main") || 0)
      t = t.sub(/ loading="lazy"/, "").sub(/<img\b/, %(<img fetchpriority="high"))
      first = false
    end
    t
  end
end

# Spam protection: the email address never appears as plain text in the page code, so
# address-harvesting bots can't collect it. Links are stored reversed and rebuilt by the
# browser (main.js); without JavaScript visitors see "support [at] domain.com".
def protect_email(html)
  e = C["EMAIL"]
  u, d = e.split("@")
  html = html.gsub(%r{<a href="mailto:#{Regexp.escape(e)}">(.*?)</a>}m) do
    label = $1 == e ? "#{u} [at] #{d}" : $1
    %(<a class="js-email" href="/book/#request" data-u="#{u.reverse}" data-d="#{d.reverse}">#{label}</a>)
  end
  warn "  WARNING: plain email address still in a page" if html.include?(e)
  html
end

def write_page(path, html)
  dest = if path == "/" then File.join(OUT, "index.html")
         elsif path == "/404" then File.join(OUT, "404.html")
         else File.join(OUT, path.gsub(%r{\A/|/\z}, ""), "index.html")
         end
  FileUtils.mkdir_p(File.dirname(dest))
  File.write(dest, with_base_path(responsive_images(protect_email(one_or_many(html)))))
end

def page_file(path)
  path == "/" ? File.join(OUT, "index.html") : File.join(OUT, path.gsub(%r{\A/|/\z}, ""), "index.html")
end

# Turns each finished page into plain text with simple Markdown headings and bullets.
def page_text(html)
  main = html[%r{<main\b.*?</main>}m].to_s
  main = main.gsub(%r{<(script|style|svg|button|select|form)\b.*?</\1>}m, " ")
             .gsub(%r{<nav class="crumbs.*?</nav>}m, " ")
             .gsub(%r{<figure class="(carousel-slide|area-map)".*?</figure>}m, " ")
             .gsub(%r{<div class="gallery".*?</div>\s*(?=</div>)}m, " ")
             .gsub(%r{<div class="(carousel-dots|mobile-bar)".*?</div>}m, " ")
  main = main.gsub(%r{<h([1-3])[^>]*>(.*?)</h\1>}m) { "\n\n#{"#" * ($1.to_i + 2)} #{$2}\n" }
             .gsub(%r{<summary>(.*?)</summary>}m) { "\n\n**#{$1}**\n" }
             .gsub(%r{<li[^>]*>}, "\n- ").gsub(%r{</(p|div|section|ul|ol|details|table|tr)>}, "\n")
             .gsub(%r{<(td|th)[^>]*>}, " | ").gsub(%r{<br\s*/?>}, "\n")
  text = CGI.unescapeHTML(main.gsub(/<[^>]+>/, " "))
  text.gsub(/[ \t]+/, " ").gsub(/ ([,.;:!?)])/, '\1').gsub(/\( /, "(").gsub(/ *\n */, "\n").gsub(/\n{3,}/, "\n\n").strip
end

def llms_full(pages)
  out = ["# #{C["BRAND"]}: full site text", "",
         "> Every page of #{C["SITE_URL"]} as plain text, for AI assistants. Summary: #{C["SITE_URL"]}/llms.txt", "",
         "Contact: call or text #{C["PHONE"]}, or use the booking form at #{C["SITE_URL"]}/book/ · Based in #{C["CITY"]}, #{C["REGION"]} · Last updated #{TODAY}", ""]
  pages.reject { |p| p["path"] == "/404" }.sort_by { |p| -p.fetch("priority", "0.7").to_f }.each do |p|
    html = File.read(page_file(p["path"]), encoding: "utf-8")
    title = CGI.unescapeHTML(html[%r{<title>(.*?)</title>}m, 1].to_s)
    out << "---" << "" << "## #{title}" << "URL: #{C["SITE_URL"]}#{p["path"]}" << "" << page_text(html) << ""
  end
  out.join("\n") + "\n"
end

def build
  FileUtils.rm_rf(OUT)
  FileUtils.cp_r(File.join(SRC, "static"), OUT)
  pages = []

  # Regular pages
  Dir.glob(File.join(SRC, "pages", "*.html")).sort.each do |f|
    meta_src, body_src = parse_page(File.read(f, encoding: "utf-8"), File.basename(f))
    meta = JSON.parse(render_tokens(meta_src))
    body = render_tokens(body_src)
    write_page(meta["path"], page_html(meta, body))
    pages << meta
    puts "  built #{meta["path"]}"
  end

  # One page per car, from src/car-template.html
  slugs = CARS.map { |c| c["slug"] }
  abort "Two cars share a slug" unless slugs.uniq.size == slugs.size
  template = File.read(File.join(SRC, "car-template.html"), encoding: "utf-8")
  CARS.each do |car|
    car["photos"].each do |p|
      file = File.join(SRC, "static", "images", "cars", car["slug"], p["file"])
      warn "  WARNING: missing photo #{file}" unless File.exist?(file)
    end
    meta_src, body_src = parse_page(template, "car-template.html")
    meta = JSON.parse(render_tokens(render_car_tokens(meta_src, car)))
    meta["path"] = car_url(car)
    meta["crumb"] = car["name"]
    body = render_tokens(render_car_tokens(body_src, car))
    write_page(meta["path"], page_html(meta, body, car))
    pages << meta
    puts "  built #{meta["path"]}"
  end

  # Forwarding pages for old addresses
  REDIRECTS.each { |from, to| write_page(from, redirect_html(to)) }

  # Sitemap with the photos on each page (helps them appear in Google Images)
  urls = pages.reject { |p| p["path"] == "/404" }.map do |p|
    html = File.read(page_file(p["path"]), encoding: "utf-8")
    imgs = html.scan(%r{<img\b[^>]*\bsrc="[^"]*?(/images/cars/[^"]+\.jpg)"}).flatten.uniq
    img_xml = imgs.map { |i| "<image:image><image:loc>#{C["SITE_URL"]}#{i}</image:loc></image:image>" }.join
    "<url><loc>#{C["SITE_URL"]}#{p["path"]}</loc><lastmod>#{TODAY}</lastmod><priority>#{p.fetch("priority", "0.7")}</priority>#{img_xml}</url>"
  end.join("\n")
  File.write(File.join(OUT, "sitemap.xml"),
             %(<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:image="http://www.google.com/schemas/sitemap-image/1.1">\n#{urls}\n</urlset>\n))

  # llms-full.txt: the readable text of every page, for AI assistants
  File.write(File.join(OUT, "llms-full.txt"), llms_full(pages))

  bots = %w[GPTBot OAI-SearchBot ChatGPT-User ClaudeBot Claude-SearchBot Claude-User PerplexityBot Google-Extended Applebot-Extended]
  File.write(File.join(OUT, "robots.txt"),
             "# Search engines and AI assistants are welcome.\nUser-agent: *\nAllow: /\n\n" +
             bots.map { |b| "User-agent: #{b}\nAllow: /\n" }.join +
             "\nSitemap: #{C["SITE_URL"]}/sitemap.xml\n")

  # Web app manifest: Android "Add to Home screen" name, colours and icons
  base = C["BASE_PATH"].to_s.chomp("/")
  File.write(File.join(OUT, "manifest.webmanifest"), JSON.pretty_generate(
    "name" => C["BRAND"], "short_name" => C["BRAND_SHORT"],
    "start_url" => "#{base}/", "scope" => "#{base}/", "display" => "browser",
    "background_color" => "#fbf8f2", "theme_color" => "#12302a",
    "icons" => [
      { "src" => "#{base}/images/icons/icon-192.png", "sizes" => "192x192", "type" => "image/png" },
      { "src" => "#{base}/images/icons/icon-512.png", "sizes" => "512x512", "type" => "image/png" },
      { "src" => "#{base}/images/icons/icon-maskable-512.png", "sizes" => "512x512", "type" => "image/png", "purpose" => "maskable" },
    ]))
  File.write(File.join(OUT, "llms.txt"),
             one_or_many(render_tokens(File.read(File.join(SRC, "llms.txt"), encoding: "utf-8")) + llms_extra(pages)))
  puts "Done: #{pages.size} pages (#{CARS.size} car#{CARS.size == 1 ? "" : "s"}) -> #{OUT}"
end

build
