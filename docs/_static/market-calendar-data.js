// Packed calendar semantics follow PriceFeeds/SPYPriceFeed.sol.
// Calendar dates are exchange-local dates, held in UTC Date objects only for layout.
globalThis.FlorinMarketCalendar = (() => {
	function word(value) {
		if (typeof value !== 'string' || !/^\d+$/.test(value)) throw new Error('Invalid calendar word.');
		const parsed = BigInt(value);
		if (parsed >= (1n << 256n)) throw new Error('Calendar word exceeds uint256.');
		return parsed;
	}

	function decode(data) {
		if (!data || data.stockMarketWord === null) throw new Error('No weekly schedule has been indexed for this price feed yet.');
		const weekly = word(data.stockMarketWord);
		if (!Array.isArray(data.holidayWords)) throw new Error('Missing holiday schedule.');
		const holidays = new Map(data.holidayWords.map(item => [word(item.key).toString(), word(item.newValue)]));
		return { weekly, holidays, fixedOffset: (weekly & (1n << 84n)) !== 0n };
	}

	function pausedRanges(date, schedule) {
		const slot = schedule.weekly >> BigInt(12 * date.getUTCDay()) & 4095n;
		const openStart = Number(slot & 63n);
		const openEnd = openStart + Number(slot >> 6n & 63n);
		const holiday = schedule.holidays.get(String(((date.getUTCMonth() + 1) << 5) | date.getUTCDate())) ?? 0n;
		const closedStart = Number(holiday & 63n);
		const closedEnd = closedStart + Number(holiday >> 6n & 63n);
		const ranges = [];
		for (let halfHour = 0; halfHour < 48; halfHour++) {
			const open = halfHour >= openStart && halfHour < openEnd;
			const holidayClosed = halfHour >= closedStart && halfHour < closedEnd;
			if (open && !holidayClosed) continue;
			const last = ranges[ranges.length - 1];
			if (last && last.end === halfHour) last.end++;
			else ranges.push({ start: halfHour, end: halfHour + 1 });
		}
		return ranges;
	}

	function exchangeDate(now, fixedOffset) {
		if (fixedOffset) return new Date(now.getTime() - 5 * 60 * 60 * 1000).toISOString().slice(0, 10);
		const parts = new Intl.DateTimeFormat('en-US', {
			timeZone: 'America/New_York', year: 'numeric', month: '2-digit', day: '2-digit',
		}).formatToParts(now);
		const part = name => parts.find(item => item.type === name).value;
		return `${part('year')}-${part('month')}-${part('day')}`;
	}

	function timeLabel(range) {
		const clock = halfHour => `${String(Math.floor(halfHour / 2)).padStart(2, '0')}:${halfHour % 2 ? '30' : '00'}`;
		return range.start === 0 && range.end === 48 ? 'All day' : `${clock(range.start)}–${clock(range.end)}`;
	}
	return { decode, pausedRanges, exchangeDate, timeLabel };
})();
