"use strict";

let version = "v1.3.0";
let bytes = 532641;

function showFileInfo() {
  const size = new Intl.NumberFormat(document.documentElement.lang, {
    style: "unit", unit: bytes >= 1e6 ? "megabyte" : "kilobyte",
    maximumFractionDigits: bytes >= 1e6 ? 1 : 0
  }).format(bytes / (bytes >= 1e6 ? 1e6 : 1000));
  document.querySelector("#file-info").textContent = version + " · ZIP · " + size;
}
showFileInfo();
document.addEventListener("site-language-change", showFileInfo);

// The HTML links directly to a verified Windows ZIP even offline or when GitHub rate-limits the API.
async function updateRelease() {
  const project = "acepleiades/SceneZOI-Barrier-Protection";
  const base = "https://github.com/" + project + "/releases";
  try {
    const response = await fetch("https://api.github.com/repos/" + project + "/releases/latest", {
      signal: AbortSignal.timeout(7000),
      headers: { Accept: "application/vnd.github+json" }
    });
    if (!response.ok) return;
    const release = await response.json();
    const tag = release.tag_name;
    if (release.prerelease || release.draft || !/^v?\d+\.\d+\.\d+$/.test(tag)) return;
    const name = "SceneZOI-Barrier-Protection-" + tag.replace(/^v/, "") + ".zip";
    const link = base + "/download/" + tag + "/" + name;
    const file = release.assets.find(asset => asset.name === name && asset.state === "uploaded"
      && asset.browser_download_url === link && Number.isSafeInteger(asset.size) && asset.size > 0);
    if (!file) return;
    version = tag;
    bytes = file.size;
    showFileInfo();
    document.querySelector("#download-link").href = link;
    document.querySelector("#release").href = base + "/tag/" + tag;
  } catch {
    // The original version, size, release notes and download still match.
  }
}
updateRelease();

function setupAutoExample() {
  const demo = document.querySelector(".demo");
  const action = demo.querySelector("#demo-action");
  const rule = demo.querySelector("#demo-rule");
  const condom = demo.querySelector("#demo-condom");
  const auto = demo.querySelector("#demo-auto");
  const state = demo.querySelector("#demo-state");
  let manual = null;

  function isVaginal() {
    return action.value === "vaginal_sex";
  }

  function toggleState(button, on) {
    button.setAttribute("aria-pressed", String(on));
    button.querySelector("b").textContent = on ? "ON" : "OFF";
  }

  function update() {
    // A manual OFF chosen outside vaginal sex becomes dormant during it.
    const automatic = !manual || (manual.limited && isVaginal());
    const recommended = rule.value === "sti" || (rule.value === "default" && isVaginal());
    const on = automatic ? recommended : manual.on;
    toggleState(condom, on);
    toggleState(auto, automatic);
    state.textContent = on ? "ON" : "OFF";
    for (const text of demo.querySelectorAll("[data-rule]")) {
      text.hidden = text.dataset.rule !== (automatic ? rule.value : "manual");
    }
  }

  function choose(on) {
    manual = { on, limited: !on && !isVaginal() };
    update();
  }

  action.addEventListener("change", update);
  rule.addEventListener("change", update);
  condom.addEventListener("click", () => choose(condom.getAttribute("aria-pressed") !== "true"));
  auto.addEventListener("click", () => {
    if (auto.getAttribute("aria-pressed") === "true") {
      choose(condom.getAttribute("aria-pressed") === "true");
    } else {
      manual = null;
      update();
    }
  });
  update();
  demo.hidden = false;
}
setupAutoExample();

const host = document.querySelector(".gallery-host");
const preview = host.querySelector(".gallery");
const button = preview.querySelector(".zoom");
const modal = document.querySelector("dialog");

if (typeof modal.showModal === "function") {
  button.hidden = false;
  function setZoom(open) {
    button.querySelector("use").setAttribute("href", open ? "#close" : "#expand");
    button.title = open ? siteText("close", "Close preview") : siteText("enlarge", "Enlarge Scene Panel");
    button.setAttribute("aria-label", button.title);
  }
  setZoom(false);
  document.addEventListener("site-language-change", () => setZoom(modal.open));
  function openPreview() {
    host.style.minHeight = host.offsetHeight + "px";
    modal.append(preview);
    setZoom(true);
    modal.showModal();
    button.focus({preventScroll:true});
  }
  button.addEventListener("click", () => modal.open ? modal.close() : openPreview());
  preview.querySelector(".screens").addEventListener("click", () => {
    if (!modal.open) openPreview();
  });
  modal.addEventListener("click", event => {
    if (event.target === modal) modal.close();
  });
  modal.addEventListener("close", () => {
    host.append(preview);
    host.style.minHeight = "";
    setZoom(false);
    button.focus({preventScroll:true});
  });
}
