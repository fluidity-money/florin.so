'use client';

import { useEffect, useState } from 'react';
import s from './landing.module.css';

export function HeroBackground() {
	const [readyTheme, setReadyTheme] = useState('');

	useEffect(() => {
		let version = 0;
		const root = document.documentElement;
		const load = () => {
			const current = ++version;
			const theme = root.dataset.theme === 'dark' ? 'dark' : 'light';
			const image = new Image();
			image.src = theme === 'dark' ? '/hero-night.webp' : '/hero.webp';
			// Never reveal a partially downloaded or undecoded painting.
			void image.decode().then(() => {
				if (current === version) setReadyTheme(theme);
			}).catch(() => {
				// Keep the black fallback if the image cannot be loaded.
			});
		};
		const observer = new MutationObserver(load);
		observer.observe(root, { attributes: true, attributeFilter: ['data-theme'] });
		load();
		return () => {
			version++;
			observer.disconnect();
		};
	}, []);

	return <div className={s.heroBg} data-ready-theme={readyTheme} aria-hidden="true" />;
}
