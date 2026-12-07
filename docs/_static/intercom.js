(() => {
	window.intercomSettings = {
		app_id: 'jb9xe7a2',
	};

	if (typeof window.Intercom === 'function') {
		window.Intercom('update', window.intercomSettings);
		return;
	}

	// Queue calls until the asynchronously loaded Messenger is ready.
	const intercom = function () {
		intercom.q.push(arguments);
	};
	intercom.q = [];
	window.Intercom = intercom;

	const script = document.createElement('script');
	script.async = true;
	script.src = 'https://widget.intercom.io/widget/jb9xe7a2';
	document.head.appendChild(script);
})();
