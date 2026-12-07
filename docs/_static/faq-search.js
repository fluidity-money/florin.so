document.addEventListener("DOMContentLoaded", () => {
	const search = document.querySelector(".faq-search");
	if (!search) return;

	const input = search.querySelector("input");
	const status = document.getElementById("faq-search-status");
	const groups = Array.from(document.querySelectorAll("#faq > section"));
	const entries = groups.flatMap((group) => Array.from(group.querySelectorAll(".faq-question-list li")));

	function filterQuestions() {
		const terms = input.value.toLocaleLowerCase().trim().split(/\s+/).filter(Boolean);
		let matches = 0;
		for (const entry of entries) {
			const title = entry.textContent.toLocaleLowerCase();
			entry.hidden = !terms.every((term) => title.includes(term));
			if (!entry.hidden) matches += 1;
		}
		for (const group of groups) {
			group.hidden = !group.querySelector(".faq-question-list li:not([hidden])");
			const outlineLink = document.querySelector(`.page-toc a[href="#${group.id}"]`);
			if (outlineLink) outlineLink.parentElement.hidden = group.hidden;
		}
		status.textContent = matches === 0
			? "No matching questions. Try different keywords."
			: `${matches} of ${entries.length} questions shown.`;
	}

	search.hidden = false;
	input.addEventListener("input", filterQuestions);
	filterQuestions();
});
