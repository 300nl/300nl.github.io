/* 300NL — site behaviour.
   Prices, blocked dates and the form endpoint come from window.MTB (written by build.rb from config). */
(function () {
  "use strict";
  var C = window.MTB || { packages: [], booked: [], depositPct: 30, minLeadDays: 2, endpoint: "", email: "", maxHours: 8 };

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
  function isoDate(d) {
    var m = String(d.getMonth() + 1).padStart(2, "0"), day = String(d.getDate()).padStart(2, "0");
    return d.getFullYear() + "-" + m + "-" + day;
  }
  /* One rate card for every service: hourly, with a minimum charge and a full-day cap. */
  function priceFor(h) {
    var base = h * C.hourly;
    if (base <= C.minimum) return { total: C.minimum, rule: "min" };
    if (base >= C.fullDay) return { total: C.fullDay, rule: "day" };
    return { total: base, rule: "hourly" };
  }
  function quote(pkgId, hours) {
    var p = pkgById(pkgId);
    if (!p) return null;
    var h = Math.min(C.fullDayHours, Math.max(1, Number(hours) || C.defaultHours));
    var pr = priceFor(h);
    var deposit = Math.round(pr.total * C.depositPct / 100);
    return { pkg: p, hours: h, base: h * C.hourly, rule: pr.rule, total: pr.total, deposit: deposit, balance: pr.total - deposit };
  }
  function dateState(value) {
    if (!value) return { ok: null, msg: "" };
    var min = new Date(); min.setHours(0, 0, 0, 0); min.setDate(min.getDate() + C.minLeadDays);
    var picked = new Date(value + "T00:00:00");
    if (picked < min) return { ok: false, msg: "Please choose a date at least " + C.minLeadDays + " days out — or call us for last-minute requests." };
    if (C.booked.indexOf(value) !== -1) return { ok: false, msg: "Sorry — the Bentley is already reserved that day. Try another date." };
    return { ok: true, msg: "Looks open! We confirm every date personally within 24 hours." };
  }

  /* ---------- Quote widgets (listing sidebar + booking form) ---------- */
  document.querySelectorAll("[data-quote]").forEach(function (form) {
    var pkgSel = form.querySelector("[name=package]");
    var hoursSel = form.querySelector("[name=hours]");
    var dateIn = form.querySelector("[name=event_date]");
    var status = form.querySelector("[data-date-status]");
    var out = form.querySelector("[data-quote-out]");
    var hidden = form.querySelector("[name=estimated_total]");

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

    function fillHours() {
      if (!hoursSel || hoursSel.options.length) return;
      for (var h = 1; h <= C.fullDayHours; h++) {
        var o = document.createElement("option"), pr = priceFor(h);
        o.value = h;
        o.textContent = h + (h === 1 ? " hour" : " hours") + " · " + money(pr.total) +
          (pr.rule === "min" ? " (minimum)" : pr.rule === "day" ? " (full day)" : "");
        hoursSel.appendChild(o);
      }
      hoursSel.value = C.defaultHours;
    }

    function render() {
      if (!pkgSel) return;
      var q = quote(pkgSel.value, hoursSel ? hoursSel.value : 0);
      if (!q) return;
      if (out) {
        out.innerHTML =
          '<div class="quote-row"><span>' + q.hours + (q.hours === 1 ? " hour" : " hours") + " × " + money(C.hourly) + "</span><span>" + money(q.base) + "</span></div>" +
          (q.rule === "min" ? '<div class="quote-row"><span>Minimum booking applies</span><span>' + money(C.minimum) + "</span></div>" : "") +
          (q.rule === "day" ? '<div class="quote-row"><span>Full-day rate (up to ' + C.fullDayHours + " hrs)</span><span>" + money(C.fullDay) + "</span></div>" : "") +
          '<div class="quote-row"><span>Delivery, set-up &amp; attendant within ' + C.radius + ' mi of ' + C.city + '</span><span>Included</span></div>' +
          '<div class="quote-row total"><span>Estimated total</span><span>' + money(q.total) + "</span></div>" +
          '<div class="quote-row due"><span>Deposit to reserve (' + C.depositPct + "%)</span><span>" + money(q.deposit) + "</span></div>" +
          '<div class="quote-row"><span>Balance due ' + C.balanceDays + ' days before</span><span>' + money(q.balance) + "</span></div>";
      }
      if (hidden) hidden.value = money(q.total) + " (deposit " + money(q.deposit) + ")";
      if (status && dateIn) {
        var s = dateState(dateIn.value);
        status.textContent = s.msg;
        status.className = "date-status" + (s.ok === true ? " ok" : s.ok === false ? " bad" : "");
      }
    }

    // Prefill from URL (?package=wedding&date=2027-06-12&hours=4&start=14:00)
    var qs = new URLSearchParams(location.search);
    if (pkgSel && qs.get("package") && pkgById(qs.get("package")).id === qs.get("package")) pkgSel.value = qs.get("package");
    fillHours();
    if (hoursSel && qs.get("hours")) hoursSel.value = qs.get("hours");
    if (dateIn && qs.get("date")) dateIn.value = qs.get("date");
    var startIn = form.querySelector("[name=start_time]");
    if (startIn && qs.get("start")) startIn.value = qs.get("start");

    if (pkgSel) pkgSel.addEventListener("change", render);
    if (hoursSel) hoursSel.addEventListener("change", render);
    if (dateIn) dateIn.addEventListener("change", render);
    render();

    /* Listing widget: hand the choices to the full booking form */
    var go = form.querySelector("[data-go-book]");
    if (go) {
      form.addEventListener("submit", function (e) {
        e.preventDefault();
        var s = dateState(dateIn && dateIn.value);
        if (s.ok === false) { status && status.focus && dateIn.focus(); return; }
        var p = new URLSearchParams();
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
    bookForm.addEventListener("submit", function (e) {
      e.preventDefault();
      if (bookForm.querySelector("[name=_gotcha]").value) return; // spam bot
      var d = dateState(bookForm.event_date.value);
      if (d.ok === false) { show("error", d.msg); bookForm.event_date.focus(); return; }
      if (!bookForm.checkValidity()) { bookForm.reportValidity(); return; }

      var data = new FormData(bookForm);
      var btn = bookForm.querySelector("button[type=submit]");

      if (C.endpoint) {
        btn.disabled = true; btn.textContent = "Sending…";
        fetch(C.endpoint, { method: "POST", body: data, headers: { Accept: "application/json" } })
          .then(function (r) { if (!r.ok) throw new Error(r.status); return r; })
          .then(function () {
            bookForm.reset();
            show("success", "<strong>Request received — thank you!</strong><br>We'll confirm availability within 24 hours and send your agreement plus a secure deposit link. Need it sooner? Call or text <a href=\"tel:" + C.phoneE164 + "\">" + C.phone + "</a>.");
          })
          .catch(function () {
            show("error", "Something went wrong sending your request. Please call or text <a href=\"tel:" + C.phoneE164 + "\">" + C.phone + "</a> or email <a href=\"mailto:" + C.email + "\">" + C.email + "</a>.");
          })
          .finally(function () { btn.disabled = false; btn.textContent = "Send booking request"; });
      } else {
        // No form service configured yet: open the visitor's email app with everything filled in.
        var lines = [];
        data.forEach(function (v, k) { if (k.charAt(0) !== "_" && v) lines.push(k.replace(/_/g, " ") + ": " + v); });
        var subject = "Bentley booking request — " + (bookForm.event_date.value || "date TBD");
        location.href = "mailto:" + C.email + "?subject=" + encodeURIComponent(subject) + "&body=" + encodeURIComponent(lines.join("\n"));
        show("success", "<strong>Almost done —</strong> your email app should open with your request filled in. Just press send. If nothing opened, email <a href=\"mailto:" + C.email + "\">" + C.email + "</a> or call/text <a href=\"tel:" + C.phoneE164 + "\">" + C.phone + "</a>.");
      }
    });
  }
})();

/* Gallery: show the illustration in any slot whose photo file hasn't been added yet. */
(function () {
  function fallback(img) {
    if (img.dataset.fellBack) return;
    img.dataset.fellBack = "1";
    img.src = ((window.MTB && window.MTB.base) || "") + "/images/bentley-r-type-illustration.svg";
    if (img.parentNode) img.parentNode.classList.add("ph-fallback");
  }
  document.querySelectorAll("img[data-fallback]").forEach(function (img) {
    if (img.complete && img.naturalWidth === 0) fallback(img);
    img.addEventListener("error", function () { fallback(img); });
  });
})();
