// The content-process half of website styling: loads the sheet that `lomo-chrome.cfg` shares into a site's document and swaps it on a change.
export class LomoSiteChild extends JSWindowActorChild {
  actorCreated() {
    Services.cpmm.sharedData.addEventListener("change", this);
  }

  didDestroy() {
    Services.cpmm.sharedData.removeEventListener("change", this);
  }

  handleEvent(event) {
    if (event.type === "change" && !event.changedKeys.includes("lomo:sites")) return;
    const utils = this.contentWindow?.windowUtils;
    if (!utils) return;
    if (this.sheet) utils.removeSheetUsingURIString(this.sheet, utils.USER_SHEET);
    this.sheet = "data:text/css;charset=utf-8," + encodeURIComponent(Services.cpmm.sharedData.get("lomo:sites") || "");
    utils.loadSheetUsingURIString(this.sheet, utils.USER_SHEET);
  }
}
