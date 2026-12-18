:last-updated: 2026-12-18

Market hours interactive calendar
=================================

Use this calendar to explore days when market actions are restricted. See
:doc:`what happens during weekends and market holidays <faq/what-happens-during-weekends-and-market-holidays>`
for which actions remain available.

.. important::

   This calendar reads the latest indexed SPY price-feed schedule. It is not a
   historical record or a guarantee of future availability: the same current
   schedule is applied to every displayed month, and holiday keys have no year.
   Token-level pauses and indexing delays can also affect availability. An empty
   day does not confirm that the live market is open.

Browse months using the arrows, return to the current month with **Today**, or
select a **Market Paused** event for its hours. Times follow the schedule's
exchange timezone: **Eastern Time (EST/EDT)**, or **fixed UTC−05:00** when daylight
saving is disabled. A pause can cover part of a day or the entire day; 24:00 means
the following midnight. Use **Refresh** to fetch updated indexed data.

Developers can read about the query and packed schedule format in
:ref:`the market-hours API example <market-hours-query>`.

.. raw:: html

   <section class="market-calendar" data-price-feed="0xb7dc3a2596e9a0571b6e104d2f1a3d35b0653862" aria-label="Indexed market pause calendar" hidden>
     <div class="market-calendar__toolbar">
       <div class="market-calendar__controls">
         <button type="button" data-calendar-action="today">Today</button>
         <button type="button" data-calendar-action="previous" aria-label="Previous month">&#8249;</button>
         <button type="button" data-calendar-action="next" aria-label="Next month">&#8250;</button>
         <button type="button" data-calendar-refresh>Refresh</button>
       </div>
       <h2 class="market-calendar__month" aria-live="polite" aria-atomic="true"></h2>
       <span class="market-calendar__badge">Exchange time</span>
     </div>
     <p data-calendar-status role="status" aria-live="polite">Loading indexed market schedule…</p>
     <p class="market-calendar__scroll-hint">On smaller screens, scroll the calendar sideways to see every day.</p>
     <div class="market-calendar__scroll" role="region" aria-label="Monthly calendar; scroll horizontally on small screens" tabindex="0">
       <table class="market-calendar__grid">
         <caption class="market-calendar__caption"></caption>
         <thead><tr><th scope="col">Sun</th><th scope="col">Mon</th><th scope="col">Tue</th><th scope="col">Wed</th><th scope="col">Thu</th><th scope="col">Fri</th><th scope="col">Sat</th></tr></thead>
         <tbody></tbody>
       </table>
     </div>
     <div class="market-calendar__details" role="status" aria-live="polite" aria-atomic="true">Select a Market Paused event for its scheduled hours.</div>
   </section>
   <noscript>Enable JavaScript to load the indexed market schedule. No market status is available without it.</noscript>
