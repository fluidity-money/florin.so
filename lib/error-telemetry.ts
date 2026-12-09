// Analytics receives only bounded scalar summaries, never error/request objects.
function field(value: unknown, key: string): unknown {
	try {
		return value && typeof value === 'object' ? Reflect.get(value, key) : undefined;
	} catch {
		return undefined;
	}
}

function safeText(value: unknown): string | undefined {
	if (typeof value !== 'string') return undefined;
	// Drop multiline RPC/request/stack diagnostics, then redact before truncating.
	return value.split(/[\r\n]/, 1)[0]
		.replace(/\b[a-z][a-z\d+.-]*:\/\/[^\s]+/gi, '[url]')
		.replace(/\b(?:authorization|bearer|password|passwd|secret|token|api[_-]?key|credential|calldata|signature|data)\b[\s"':=]+[^,;]+/gi, '[redacted]')
		.replace(/0x[\da-f]+/gi, '[hex]')
		.replace(/\b[^\s@]+@[^\s@]+\b/g, '[credential]')
		.replace(/[A-Za-z\d_+/=-]{40,}/g, '[opaque]')
		.replace(/\s+/g, ' ').trim().slice(0, 180) || undefined;
}

export function safeErrorDetails(error: unknown, messages = true) {
	const details: Record<string, string | number> = {};
	const seen = new Set<unknown>();
	for (let depth = 0; error && depth < 4 && !seen.has(error); depth++) {
		seen.add(error);
		const prefix = depth === 0 ? 'error_' : `error_cause_${depth}_`;
		for (const key of ['name', 'code', ...(messages ? ['reason', 'shortMessage'] : [])]) {
			const value = field(error, key);
			const safe = key === 'code' && typeof value === 'number' && Number.isFinite(value)
				? value : safeText(value);
			if (safe !== undefined) details[prefix + key] = safe;
		}
		if (messages && !details[prefix + 'shortMessage']) {
			const message = safeText(field(error, 'message'));
			if (message) details[prefix + 'shortMessage'] = message;
		}
		error = field(error, 'cause');
	}
	return details;
}

export type TransactionFailureContext = {
	failure_stage: 'switching' | 'fresh_reads' | 'validation' | 'simulation' | 'wallet_submission' | 'receipt_waiting' | 'post_confirm_processing';
	tx_hash?: `0x${string}`;
	replacement_hash?: `0x${string}`;
	replacement_reason?: 'repriced' | 'replaced' | 'cancelled';
	receipt_status?: 'success' | 'reverted';
};
