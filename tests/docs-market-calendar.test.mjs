import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';

const context = vm.createContext({ Intl, Date });
vm.runInContext(readFileSync(new URL('../docs/_static/market-calendar-data.js', import.meta.url), 'utf8'), context);
const { decode, pausedRanges, exchangeDate, timeLabel } = context.FlorinMarketCalendar;
const weekly = '2952343954079768117800';
const schedule = (holidayWords = [], stockMarketWord = weekly) => decode({ stockMarketWord, holidayWords });
const ranges = (day, data = schedule()) => JSON.parse(JSON.stringify(pausedRanges(new Date(`${day}T00:00:00Z`), data)));

test('weekly half-hour windows are Sunday first, including partial-day pauses', () => {
	assert.deepEqual(ranges('2026-12-20'), [{ start: 0, end: 40 }]);
	assert.deepEqual(ranges('2026-12-21'), []);
	assert.deepEqual(ranges('2026-12-25'), [{ start: 40, end: 48 }]);
	assert.deepEqual(ranges('2026-12-26'), [{ start: 0, end: 48 }]);
});

test('holidays close, never open, with zero clearing and no year', () => {
	assert.deepEqual(ranges('2026-12-24', schedule([{ key: '408', newValue: '1434' }])), [{ start: 26, end: 48 }]);
	assert.deepEqual(ranges('2026-12-24', schedule([{ key: '408', newValue: '3072' }])), [{ start: 0, end: 48 }]);
	assert.deepEqual(ranges('2026-12-24', schedule([{ key: '408', newValue: '0' }])), []);
	assert.deepEqual(ranges('2027-12-24', schedule([{ key: '408', newValue: '3072' }])), [{ start: 0, end: 48 }]);
	assert.deepEqual(ranges('2026-12-26', schedule([{ key: '410', newValue: '0' }])), [{ start: 0, end: 48 }]);
});

test('null is unavailable, zero is closed, malformed words are rejected', () => {
	assert.throws(() => schedule([], null), /No weekly schedule/);
	assert.deepEqual(ranges('2026-12-21', schedule([], '0')), [{ start: 0, end: 48 }]);
	for (const value of [123, '-1', 'oops', (1n << 256n).toString()]) assert.throws(() => schedule([], value));
	assert.throws(() => decode({ stockMarketWord: weekly }));
});

test('disjoint pauses, half-hour edges, zero duration and high bits follow contract masks', () => {
	const word = ((20n | (20n << 6n)) << 12n).toString();
	assert.deepEqual(ranges('2026-12-21', schedule([{ key: '405', newValue: String(30 + (2 << 6)) }], word)), [
		{ start: 0, end: 20 }, { start: 30, end: 32 }, { start: 40, end: 48 },
	]);
	assert.deepEqual(ranges('2026-12-21', schedule([], (63n << 12n).toString())), [{ start: 0, end: 48 }]);
	assert.deepEqual(ranges('2026-12-21', schedule([], (BigInt(weekly) | (1n << 200n)).toString())), []);
	assert.equal(timeLabel({ start: 27, end: 48 }), '13:30–24:00');
	assert.equal(timeLabel({ start: 0, end: 48 }), 'All day');
});

test('exchange dates respect Eastern DST and fixed UTC minus five, not viewer timezone', () => {
	assert.equal(decode({ stockMarketWord: (BigInt(weekly) | (1n << 84n)).toString(), holidayWords: [] }).fixedOffset, true);
	assert.equal(exchangeDate(new Date('2027-07-01T04:30:00Z'), false), '2027-07-01');
	assert.equal(exchangeDate(new Date('2027-07-01T04:30:00Z'), true), '2027-06-30');
	assert.equal(exchangeDate(new Date('2027-01-01T04:30:00Z'), false), '2026-12-31');
});
