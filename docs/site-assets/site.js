"use strict";

let version = "v1.2.1";
let bytes = 532583;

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
