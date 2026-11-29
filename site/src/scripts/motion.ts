// Мягкое появление блоков при прокрутке. Без движения, если человек его отключил.
export function startReveal() {
  if (matchMedia("(prefers-reduced-motion: reduce)").matches || !("IntersectionObserver" in window)) return;
  document.documentElement.classList.add("motion");
  const seen = new IntersectionObserver((entries) => {
    for (const entry of entries) {
      if (!entry.isIntersecting) continue;
      entry.target.classList.add("reveal--in");
      seen.unobserve(entry.target);
    }
  }, { rootMargin: "0px 0px -5% 0px" });
  const watch = (root: ParentNode) =>
    root.querySelectorAll(".reveal:not(.reveal--in)").forEach((el) => seen.observe(el));
  watch(document);
  new MutationObserver((changes) => {
    for (const change of changes) {
      change.addedNodes.forEach((node) => {
        if (!(node instanceof Element)) return;
        if (node.matches(".reveal")) seen.observe(node);
        watch(node);
      });
    }
  }).observe(document.body, { childList: true, subtree: true });
}
