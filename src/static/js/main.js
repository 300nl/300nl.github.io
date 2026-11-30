/* Northeast Ohio Studio Cars — site behaviour.
   Cars, prices, blocked dates and the form endpoint come from window.MTB (written by build.rb from CONFIG and CARS). */
(function () {
  "use strict";
  var C = window.MTB || { packages: [], cars: [], depositPct: 30, minLeadDays: 2, endpoint: "" };
  function rev(t) { return String(t || "").split("").reverse().join(""); }
  if (!C.email && C.emailUser) C.email = rev(C.emailUser) + "@" + rev(C.emailDomain);

  /* ---------- Email links: rebuilt in the browser so bots can't harvest them ---------- */
  document.querySelectorAll("a.js-email").forEach(function (a) {
    var e = rev(a.getAttribute("data-u")) + "@" + rev(a.getAttribute("data-d"));
    a.href = "mailto:" + e;
    if (a.textContent.indexOf("[at]") !== -1) a.textContent = e;
  });

  /* ---------- Mobile nav ---------- */
  var toggle = document.querySelector(".nav-toggle");
  var links = document.getElementById("nav-links");
  if (toggle && links) {
    var setOpen = function (open) {
      links.classList.toggle("open", open);
      toggle.setAttribute("aria-expanded", open ? "true" : "false");
      toggle.textContent = open ? "Close" : "Menu";
    };
    toggle.addEventListener("click", function () { setOpen(!links.classList.contains("open")); });
    links.addEventListener("click", function (e) { if (e.target.closest("a")) setOpen(false); });
    document.addEventListener("keydown", function (e) { if (e.key === "Escape") setOpen(false); });
  }

  /* ---------- Helpers ---------- */
  function money(n) { return "$" + Math.round(n).toLocaleString("en-US"); }
  function pkgById(id) {
    for (var i = 0; i < C.packages.length; i++) if (C.packages[i].id === id) return C.packages[i];
    return C.packages[0];
  }
  function carBySlug(slug) {
    for (var i = 0; i < C.cars.length; i++) if (C.cars[i].slug === slug) return C.cars[i];
    return null;
  }
  function isoDate(d) {
    var m = String(d.getMonth() + 1).padStart(2, "0"), day = String(d.getDate()).padStart(2, "0");
    return d.getFullYear() + "-" + m + "-" + day;
  }
  /* Each car: hourly rate, with a minimum charge and a full-day cap. Same rates for every service. */
  function priceFor(car, h) {
    var base = h * car.hourly;
    if (base <= car.minimum) return { total: car.minimum, rule: "min" };
    if (base >= car.fullDay) return { total: car.fullDay, rule: "day" };
    return { total: base, rule: "hourly" };
  }
  function quote(car, pkgId, hours) {
    var p = pkgById(pkgId);
    if (!p || !car) return null;
    var h = Math.min(car.fullDayHours, Math.max(1, Number(hours) || C.defaultHours));
    var pr = priceFor(car, h);
    var deposit = Math.round(pr.total * C.depositPct / 100);
    return { car: car, pkg: p, hours: h, base: h * car.hourly, rule: pr.rule, total: pr.total, deposit: deposit, balance: pr.total - deposit };
  }
  function dateState(value, car) {
    if (!value) return { ok: null, msg: "" };
    var min = new Date(); min.setHours(0, 0, 0, 0); min.setDate(min.getDate() + C.minLeadDays);
    var picked = new Date(value + "T00:00:00");
    if (picked < min) return { ok: false, msg: "Please choose a date at least " + C.minLeadDays + " days out — or call us for last-minute requests." };
    if (car && car.booked.indexOf(value) !== -1) return { ok: false, msg: "Sorry — the " + car.name + " is already reserved that day. Try another date" + (C.cars.length > 1 ? " or another car." : ".") };
  return { ok: true, msg: "" };
}
// Booking hours window (from settings): start no earlier than dayStart, finish by dayEnd.
function toMin(t) { var m = /^(\d{1,2}):(\d{2})/.exec(t || ""); return m ? Number(m[1]) * 60 + Number(m[2]) : null; }
function clock(mins) { var h = Math.floor(mins / 60), m = mins % 60; return ((h + 11) % 12 + 1) + (m ? ":" + (m < 10 ? "0" : "") + m : "") + (h < 12 ? "am" : "pm"); }
function timeState(start, hours) {
  var s = toMin(start), open = toMin(C.dayStart || "07:00"), close = toMin(C.dayEnd || "20:00");
  hours = Number(hours) || 0;
  if (s === null) return { ok: null, msg: "" };
  if (s < open) return { ok: false, msg: "Bookings run " + clock(open) + "–" + clock(close) + ". Please choose a start time from " + clock(open) + "." };
  if (s + hours * 60 > close) {
    var latest = close - hours * 60;
    return { ok: false, msg: latest >= open
      ? "Bookings must finish by " + clock(close) + ". For " + hours + " hour" + (hours === 1 ? "" : "s") + ", the latest start is " + clock(latest) + "."
      : hours + " hours won't fit between " + clock(open) + " and " + clock(close) + "." };
  }
  return { ok: true, msg: "" };
}

  /* ---------- Quote widgets (car page sidebar + booking form) ---------- */
  var qs = new URLSearchParams(location.search);
  document.querySelectorAll("[data-quote]").forEach(function (form) {
    var carIn = form.querySelector("[name=car]");      // <select> or hidden <input> on a car page
    var pkgSel = form.querySelector("[name=package]");
    var hoursSel = form.querySelector("[name=hours]");
    var dateIn = form.querySelector("[name=event_date]");
    var startIn = form.querySelector("[name=start_time]");
    var status = form.querySelector("[data-date-status]");
    var out = form.querySelector("[data-quote-out]");
    var hidden = form.querySelector("[name=estimated_total]");

    function currentCar() { return (carIn && carBySlug(carIn.value)) || C.cars[0]; }

    if (carIn && carIn.tagName === "SELECT" && qs.get("car") && carBySlug(qs.get("car"))) carIn.value = qs.get("car");
    if (pkgSel && !pkgSel.options.length) {
      C.packages.forEach(function (p) {
        var o = document.createElement("option");
        o.value = p.id; o.textContent = p.name;
        pkgSel.appendChild(o);
      });
      if (pkgSel.getAttribute("data-default")) pkgSel.value = pkgSel.getAttribute("data-default");
    }
    if (dateIn) {
      var min = new Date(); min.setDate(min.getDate() + C.minLeadDays);
      dateIn.min = isoDate(min);
    }

    // Hours list shows the price for each length with the selected car's rates.
    function fillHours() {
      if (!hoursSel) return;
      var car = currentCar(), keep = Number(hoursSel.value) || C.defaultHours;
      hoursSel.innerHTML = "";
      for (var h = 1; h <= car.fullDayHours; h++) {
        var o = document.createElement("option"), pr = priceFor(car, h);
        o.value = h;
        o.textContent = h + (h === 1 ? " hour" : " hours") + " · " + money(pr.total) +
          (pr.rule === "min" ? " (minimum)" : pr.rule === "day" ? " (full day)" : "");
        hoursSel.appendChild(o);
      }
      hoursSel.value = Math.min(keep, car.fullDayHours);
    }

    function render() {
      if (!pkgSel) return;
      var car = currentCar();
      var q = quote(car, pkgSel.value, hoursSel ? hoursSel.value : 0);
      if (!q) return;
      if (out) {
        out.innerHTML =
          (C.cars.length > 1 || (carIn && carIn.tagName === "SELECT") ? '<div class="quote-row"><span><strong>' + car.name + "</strong></span><span></span></div>" : "") +
          '<div class="quote-row"><span>' + q.hours + (q.hours === 1 ? " hour" : " hours") + " × " + money(car.hourly) + "</span><span>" + money(q.base) + "</span></div>" +
          (q.rule === "min" ? '<div class="quote-row"><span>Minimum booking applies</span><span>' + money(car.minimum) + "</span></div>" : "") +
          (q.rule === "day" ? '<div class="quote-row"><span>Full-day rate (up to ' + car.fullDayHours + " hrs)</span><span>" + money(car.fullDay) + "</span></div>" : "") +
          '<div class="quote-row"><span>Delivery, set-up &amp; attendant within ' + C.radius + ' mi of ' + C.city + '</span><span>Included</span></div>' +
          '<div class="quote-row total"><span>Estimated total</span><span>' + money(q.total) + "</span></div>" +
          '<div class="quote-row due"><span>Deposit to reserve (' + C.depositPct + "%)</span><span>" + money(q.deposit) + "</span></div>" +
          '<div class="quote-row"><span>Balance due ' + C.balanceDays + ' days before</span><span>' + money(q.balance) + "</span></div>";
      }
      if (hidden) hidden.value = car.name + ": " + money(q.total) + " (deposit " + money(q.deposit) + ")";
      if (status) {
        var s = dateIn ? dateState(dateIn.value, car) : { ok: null, msg: "" };
        var t = startIn ? timeState(startIn.value, q.hours) : { ok: null, msg: "" };
        var problem = s.ok === false ? s : (t.ok === false ? t : null);
        status.textContent = problem ? problem.msg : "";
        status.className = "date-status" + (problem ? " bad" : "");
      }
    }

    // Prefill from URL (?car=...&package=wedding&date=2027-06-12&hours=4&start=14:00)
    if (pkgSel && qs.get("package") && pkgById(qs.get("package")).id === qs.get("package")) pkgSel.value = qs.get("package");
    fillHours();
    if (hoursSel && qs.get("hours")) hoursSel.value = qs.get("hours");
    if (dateIn && qs.get("date")) dateIn.value = qs.get("date");
    if (startIn && qs.get("start")) startIn.value = qs.get("start");

    if (carIn && carIn.tagName === "SELECT") carIn.addEventListener("change", function () { fillHours(); render(); });
    if (pkgSel) pkgSel.addEventListener("change", render);
    if (hoursSel) hoursSel.addEventListener("change", render);
    if (dateIn) dateIn.addEventListener("change", render);
    if (startIn) { startIn.addEventListener("change", render); startIn.addEventListener("input", render); }
    render();

    /* Car page / widget: hand the choices to the full booking form */
    var go = form.querySelector("[data-go-book]");
    if (go) {
      form.addEventListener("submit", function (e) {
        e.preventDefault();
        var s = dateState(dateIn && dateIn.value, currentCar());
        if (s.ok === false) { if (dateIn) dateIn.focus(); return; }
        var tw = timeState(startIn && startIn.value, hoursSel && hoursSel.value);
        if (tw.ok === false) { render(); if (startIn) startIn.focus(); return; }
        var p = new URLSearchParams();
        p.set("car", currentCar().slug);
        p.set("package", pkgSel.value);
        if (hoursSel) p.set("hours", hoursSel.value);
        if (dateIn && dateIn.value) p.set("date", dateIn.value);
        if (startIn && startIn.value) p.set("start", startIn.value);
        location.href = go.getAttribute("data-go-book") + "?" + p.toString() + "#request";
      });
    }
  });

  /* ---------- Booking request submission ---------- */
  var bookForm = document.getElementById("booking-form");
  if (bookForm) {
    var msg = document.getElementById("form-msg");
    function show(kind, html) {
      msg.className = "form-msg show " + kind;
      msg.innerHTML = html;
      msg.scrollIntoView({ behavior: "smooth", block: "center" });
    }
    // ---- Spam protection ----
    var formStart = Date.now();
    var tsField = bookForm.querySelector("[name=_form_time]");
    var LAST_KEY = "neo-last-request";
    function lastSent() { try { return Number(localStorage.getItem(LAST_KEY)) || 0; } catch (err) { return 0; } }
    function markSent() { try { localStorage.setItem(LAST_KEY, String(Date.now())); } catch (err) {} }
    function linkCount(text) { return (String(text).match(/https?:\/\/|www\.|\.(com|net|ru|xyz|top|info)\b\//gi) || []).length; }

    bookForm.addEventListener("submit", function (e) {
      e.preventDefault();
      // 1. Hidden trap field: people never see it, bots fill it in. Pretend it worked, send nothing.
      if (bookForm.querySelector("[name=_gotcha]").value) { show("success", "<strong>Request received — thank you!</strong>"); return; }
      // 2. Filled in faster than a person could (this form takes real people well over 10 seconds).
      var secs = (Date.now() - formStart) / 1000;
      if (tsField) tsField.value = Math.round(secs) + "s";
      if (secs < 6) { show("error", "That was quick! Please check your details, then press send again."); formStart = Date.now() - 4000; return; }
      // 3. Messages stuffed with web links are almost always spam.
      var free = [bookForm.notes && bookForm.notes.value, bookForm.contacts && bookForm.contacts.value, bookForm.location_address && bookForm.location_address.value].join(" ");
      if (linkCount(free) > 0) { show("error", "Please remove web links from your message and send again. You can mention a website by name."); return; }
      // 4. One request per minute from the same browser.
      if (Date.now() - lastSent() < 60000) { show("error", "You just sent a request, so we've got it. If you need to change something, call or text <a href=\"tel:" + C.phoneE164 + "\">" + C.phone + "</a>."); return; }
      var d = dateState(bookForm.event_date.value, carBySlug(bookForm.car && bookForm.car.value) || C.cars[0]);
      if (d.ok === false) { show("error", d.msg); bookForm.event_date.focus(); return; }
      var tw = timeState(bookForm.start_time.value, bookForm.hours.value);
      if (tw.ok === false) { show("error", tw.msg); bookForm.start_time.focus(); return; }
      if (!bookForm.checkValidity()) { bookForm.reportValidity(); return; }

      var data = new FormData(bookForm);
      var btn = bookForm.querySelector("button[type=submit]");

      if (C.endpoint) {
        btn.disabled = true; btn.textContent = "Sending…";
        fetch(C.endpoint, { method: "POST", body: data, headers: { Accept: "application/json" } })
          .then(function (r) { if (!r.ok) throw new Error(r.status); return r; })
          .then(function () {
            markSent();
            bookForm.reset();
            show("success", "<strong>Request received — thank you!</strong><br>We'll confirm availability within 24 hours and send your agreement plus a secure deposit link. Need it sooner? Call or text <a href=\"tel:" + C.phoneE164 + "\">" + C.phone + "</a>.");
          })
          .catch(function () {
            show("error", "Something went wrong sending your request. Please call or text <a href=\"tel:" + C.phoneE164 + "\">" + C.phone + "</a>.");
          })
          .finally(function () { btn.disabled = false; btn.textContent = "Send booking request"; });
      } else {
        // No form service configured yet: open the visitor's email app with everything filled in.
        var lines = [];
        data.forEach(function (v, k) { if (k.charAt(0) !== "_" && v) lines.push(k.replace(/_/g, " ") + ": " + v); });
        var carName = (carBySlug(bookForm.car && bookForm.car.value) || C.cars[0]).name;
        var subject = carName + " booking request — " + (bookForm.event_date.value || "date TBD");
        markSent();
        location.href = "mailto:" + C.email + "?subject=" + encodeURIComponent(subject) + "&body=" + encodeURIComponent(lines.join("\n"));
        show("success", "<strong>Almost done —</strong> your email app should open with your request filled in. Just press send. If nothing opened, call or text <a href=\"tel:" + C.phoneE164 + "\">" + C.phone + "</a>.");
      }
    });
  }
})();

/* Gallery: show the illustration in any slot whose photo file hasn't been added yet. */
(function () {
  function fallback(img) {
    if (img.dataset.fellBack) return;
    img.dataset.fellBack = "1";
    img.src = ((window.MTB && window.MTB.base) || "") + "/images/classic-car-illustration.svg";
    if (img.parentNode) img.parentNode.classList.add("ph-fallback");
  }
  document.querySelectorAll("img[data-fallback]").forEach(function (img) {
    if (img.complete && img.naturalWidth === 0) fallback(img);
    img.addEventListener("error", function () { fallback(img); });
  });
})();

/* Car photo carousel: swipe (native scroll-snap), arrow buttons, dots, counter, keyboard,
   and grid photos at the top of the page that jump to their slide. */
(function () {
  document.querySelectorAll("[data-carousel]").forEach(function (box) {
    var track = box.querySelector("[data-track]");
    var slides = track.children;
    var prev = box.querySelector("[data-prev]");
    var next = box.querySelector("[data-next]");
    var current = box.querySelector("[data-current]");
    var dots = box.querySelectorAll("[data-dot]");
    var index = 0;

    // Show slide i in the counter, dots and buttons.
    function show(i) {
      index = i;
      current.textContent = i + 1;
      prev.disabled = i === 0;
      next.disabled = i === slides.length - 1;
      dots.forEach(function (d, n) { if (n === i) d.setAttribute("aria-current", "true"); else d.removeAttribute("aria-current"); });
    }
    var target = null;  // slide we are scrolling to after a button/dot click
    function go(i, smooth) {
      i = Math.max(0, Math.min(slides.length - 1, i));
      target = i;
      show(i);
      track.scrollTo({ left: i * track.clientWidth, behavior: smooth === false ? "instant" : "smooth" });
    }
    // After a swipe, follow wherever the track settled.
    var timer;
    track.addEventListener("scroll", function () {
      clearTimeout(timer);
      timer = setTimeout(function () {
        var i = Math.round(track.scrollLeft / Math.max(1, track.clientWidth));
        if (target !== null && i !== target) return;  // still travelling to a clicked slide
        target = null;
        if (i !== index) show(i);
      }, 80);
    }, { passive: true });
    prev.addEventListener("click", function () { go(index - 1); });
    next.addEventListener("click", function () { go(index + 1); });
    dots.forEach(function (d) { d.addEventListener("click", function () { go(Number(d.getAttribute("data-dot"))); }); });
    track.addEventListener("keydown", function (e) {
      if (e.key === "ArrowRight") { e.preventDefault(); go(index + 1); }
      if (e.key === "ArrowLeft") { e.preventDefault(); go(index - 1); }
    });
    window.addEventListener("resize", function () { go(index, false); });

    // Grid photos (and #photo-N links) open that photo in the carousel.
    function openSlide(i) {
      box.scrollIntoView({ behavior: "smooth", block: "center" });
      go(i, false);
    }
    document.querySelectorAll("[data-slide-link]").forEach(function (a) {
      a.addEventListener("click", function (e) { e.preventDefault(); openSlide(Number(a.getAttribute("data-slide-link"))); });
    });
    var m = location.hash.match(/^#photo-(\d+)$/);
    if (m) setTimeout(function () { openSlide(Number(m[1]) - 1); }, 50);
    show(0);
  });
})();
