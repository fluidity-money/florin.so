document.addEventListener('DOMContentLoaded', () => {
	const calendar = document.querySelector('.market-calendar');
	if (!calendar) return;
	const { decode, pausedRanges, exchangeDate, timeLabel } = globalThis.FlorinMarketCalendar;
	let schedule = null;
	let today = new Date(`${exchangeDate(new Date(), false)}T00:00:00Z`);
	let month = new Date(Date.UTC(today.getUTCFullYear(), today.getUTCMonth(), 1));
	const monthFormat = new Intl.DateTimeFormat('en', { month: 'long', year: 'numeric', timeZone: 'UTC' });
	const dayFormat = new Intl.DateTimeFormat('en', { dateStyle: 'full', timeZone: 'UTC' });
	const dateKey = date => date.toISOString().slice(0, 10);

	function dayCell(date) {
		const cell = document.createElement('td');
		const number = document.createElement('time');
		number.dateTime = dateKey(date);
		number.textContent = date.getUTCDate();
		number.setAttribute('aria-label', dayFormat.format(date));
		if (date.getUTCMonth() !== month.getUTCMonth()) cell.classList.add('is-outside');
		if (dateKey(date) === dateKey(today)) number.setAttribute('aria-current', 'date');
		cell.append(number);
		for (const range of schedule ? pausedRanges(date, schedule) : []) {
			const zone = schedule.fixedOffset ? 'UTC−05:00' : 'Eastern Time';
			const detail = `${timeLabel(range)} (${zone})`;
			const button = document.createElement('button');
			button.type = 'button';
			button.className = 'market-calendar__event';
			button.append(document.createTextNode('Market Paused'));
			const hours = document.createElement('span');
			hours.className = 'market-calendar__hours';
			hours.textContent = timeLabel(range);
			button.append(hours);
			button.setAttribute('aria-label', `Market Paused, ${dayFormat.format(date)}, ${detail}`);
			button.addEventListener('click', () => {
				calendar.querySelector('.market-calendar__details').textContent =
					`Market Paused — ${dayFormat.format(date)}. ${detail}. Based on the latest indexed schedule, not historical or guaranteed future availability.`;
			});
			cell.append(button);
		}
		return cell;
	}

	function render() {
		const label = monthFormat.format(month);
		calendar.querySelector('.market-calendar__month').textContent = label;
		calendar.querySelector('caption').textContent = `${label} — indexed scheduled market pauses`;
		calendar.querySelector('.market-calendar__details').textContent = schedule
			? 'Select a Market Paused event for its scheduled hours.'
			: 'Schedule unavailable; empty dates do not indicate an open market.';
		const body = calendar.querySelector('tbody');
		body.replaceChildren();
		const days = new Date(Date.UTC(month.getUTCFullYear(), month.getUTCMonth() + 1, 0)).getUTCDate();
		const weeks = Math.ceil((month.getUTCDay() + days) / 7);
		for (let week = 0; week < weeks; week++) {
			const row = document.createElement('tr');
			for (let weekday = 0; weekday < 7; weekday++) {
				const date = new Date(Date.UTC(month.getUTCFullYear(), month.getUTCMonth(), 1 - month.getUTCDay() + week * 7 + weekday));
				row.append(dayCell(date));
			}
			body.append(row);
		}
	}

	calendar.querySelectorAll('[data-calendar-action]').forEach(button => {
		button.addEventListener('click', () => {
			const action = button.dataset.calendarAction;
			const now = new Date(`${exchangeDate(new Date(), schedule?.fixedOffset ?? false)}T00:00:00Z`);
			month = action === 'today'
				? new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), 1))
				: new Date(Date.UTC(month.getUTCFullYear(), month.getUTCMonth() + (action === 'next' ? 1 : -1), 1));
			render();
		});
	});
	const status = calendar.querySelector('[data-calendar-status]');
	const refresh = calendar.querySelector('[data-calendar-refresh]');
	async function load() {
		refresh.disabled = true;
		calendar.setAttribute('aria-busy', 'true');
		schedule = null;
		render();
		status.textContent = 'Loading indexed market schedule…';
		const controller = new AbortController();
		const timeout = setTimeout(() => controller.abort(), 15000);
		try {
			const response = await fetch('https://graph.superposition.so/robinhood-testnet/florin', {
				method: 'POST', headers: { 'Content-Type': 'application/json' }, signal: controller.signal,
				body: JSON.stringify({
					query: 'query MarketHours($priceFeed: Address!) { marketHours(priceFeed: $priceFeed) { stockMarketWord holidayWords { key newValue } } }',
					variables: { priceFeed: calendar.dataset.priceFeed },
				}),
			});
			if (!response.ok) throw new Error(`Request failed (HTTP ${response.status}).`);
			const result = await response.json();
			if (result.errors?.length) throw new Error(result.errors[0].message || 'GraphQL request failed.');
			schedule = decode(result.data?.marketHours);
			today = new Date(`${exchangeDate(new Date(), schedule.fixedOffset)}T00:00:00Z`);
			calendar.querySelector('.market-calendar__badge').textContent = schedule.fixedOffset ? 'UTC−05:00 · fixed' : 'Eastern Time · EST/EDT';
			const block = result.extensions?.florinIndexedBlock;
			status.textContent = `Loaded latest indexed schedule${block ? ` at block ${block}` : ''}. Displayed dates apply this snapshot; use Refresh to check for updates.`;
		} catch (error) {
			status.textContent = `Unable to load market hours. ${error.name === 'AbortError' ? 'The request timed out.' : error.message} Use Refresh to retry. Empty dates do not indicate an open market.`;
		} finally {
			clearTimeout(timeout);
			refresh.disabled = false;
			calendar.setAttribute('aria-busy', 'false');
			render();
		}
	}
	refresh.addEventListener('click', load);
	calendar.hidden = false;
	load();
});
