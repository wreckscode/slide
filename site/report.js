// Mistake or wish. The game packs what it knows into the address, behind the #, which a browser never sends anywhere.
const field = (id) => document.getElementById(id);
const [what, game, curseforge, github] = ["what", "game", "curseforge", "github"].map(field);

const unpack = async (packed, way) => {
  const bytes = Uint8Array.from(atob(packed.replaceAll("-", "+").replaceAll("_", "/")), (one) => one.charCodeAt(0));
  return new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream(way))).text();
};
// Half an address, or something else behind the #: the field stays empty and says how to fill it.
const fill = async () => {
  const packed = location.hash.slice(1);
  if (packed.length > 20) game.value = await unpack(packed, "deflate-raw").catch(() => unpack(packed, "deflate")).catch(() => "");
};
addEventListener("hashchange", fill);
fill();

// Only with a word about what happened.
const ready = (event) => what.reportValidity() || event.preventDefault();

// Copied at once and not with the newer way, which some browsers refuse when a page opens in the same moment.
curseforge.addEventListener("click", (event) => {
  if (!ready(event)) return;
  const all = document.createElement("textarea");
  all.value = [what.value.trim(), game.value.trim()].filter(Boolean).join("\n\n");
  document.body.append(all);
  all.select();
  const copied = document.execCommand("copy");
  all.remove();
  if (copied) curseforge.lastElementChild.textContent = "Copied, paste it there";
});
what.addEventListener("input", () => { curseforge.lastElementChild.textContent = "Copy and open CurseForge"; });

// The form there has the same fields by name. What is too long for an address loses its last lines.
github.addEventListener("click", (event) => {
  if (!ready(event)) return;
  const text = game.value.trim();
  const [, version, played, , as] = text.match(/^Slide UI (\S+), (Retail|WoW Forever)([ \d.]*), (.+)/) ?? [];
  const url = new URL(github.href);
  const set = (key, value) => value ? url.searchParams.set(key, value) : url.searchParams.delete(key);
  set("version", version);
  set("game", played);
  set("what", what.value.trim());
  set("who", as);
  let errors = text;
  do { set("errors", errors); errors = errors.slice(0, -200); } while (url.href.length > 7500 && errors);
  github.href = url.href;
});
