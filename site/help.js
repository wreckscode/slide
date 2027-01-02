// One answer at a time. Each question has an address of its own, such as ui/help/#macro, to send to somebody.
const asks = all(".ask");
const open = (ask) => asks.forEach((one) => {
  one.setAttribute("aria-expanded", one === ask);
  document.getElementById(one.getAttribute("aria-controls")).hidden = one !== ask;
});
const asked = () => { const ask = asks.find((one) => `#${one.id}` === location.hash); if (ask) { open(ask); ask.scrollIntoView({ block: "nearest" }); } };
asks.forEach((ask) => ask.addEventListener("click", () => {
  const before = ask.getBoundingClientRect().top;
  open(ask);
  // On a phone the answer above it closes. Safari would let the question slide out of sight.
  scrollBy({ top: ask.getBoundingClientRect().top - before, behavior: "instant" });
  history.replaceState(null, "", `#${ask.id}`);
}));
addEventListener("hashchange", asked);
asked();
