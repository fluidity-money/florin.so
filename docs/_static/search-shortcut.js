document.addEventListener('keydown', (event) => {
	if (event.defaultPrevented || event.isComposing || event.altKey || event.shiftKey
		|| !(event.ctrlKey || event.metaKey) || event.key.toLowerCase() !== 'k') return;

	const input = document.querySelector('.quick-search input[name="q"]')
		|| document.querySelector('input[name="q"]');
	if (!input || input.disabled) return;

	event.preventDefault();
	const navigation = document.querySelector('.mobile-nav-state');
	if (navigation && window.matchMedia('(width < 800px)').matches) {
		navigation.checked = true;
	}
	input.focus();
	input.select();
});
