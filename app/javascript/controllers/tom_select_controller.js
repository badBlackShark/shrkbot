import { Controller } from "@hotwired/stimulus"
import TomSelect from "tom-select"
import { enableBlankOption } from "lib/blank_option"
import { categoryOptions } from "lib/category_options"
import { noResultsHtml } from "lib/no_results"

// Options are flex rows. Search highlighting wraps each matched word in its
// own element, and a flex row drops the bare space between two of them, so
// the label needs a single inline wrapper.
const optionLabel = (data, escape) => `<span>${escape(data.text)}</span>`
const plainOption = (data, escape) => `<div>${optionLabel(data, escape)}</div>`

export default class extends Controller {
  static values = { placeholder: String, prefix: String, colorDots: Boolean, lockIcon: String, create: Boolean, searchUrl: String, searchFailed: String, maxItems: Number, fixed: Boolean, delimiter: { type: String, default: "," }, submitOnPick: Boolean }

  connect() {
    this.select = new TomSelect(this.element, {
      placeholder: this.placeholderValue || undefined,
      allowEmptyOption: enableBlankOption(this.element, this.placeholderValue),
      maxOptions: null,
      plugins: this.plugins(),
      render: this.renderers(),
      create: this.createValue || false,
      createOnBlur: this.createValue,
      delimiter: this.delimiterValue,
      persist: this.createValue ? false : undefined,
      ...this.remoteSearch(),
      ...this.fixedOptions()
    })
    this.describeFocusNode()
    if (this.submitOnPickValue) this.select.on("change", (value) => value && this.element.form.requestSubmit())
  }

  fixedOptions() {
    return this.fixedValue ? { controlInput: null } : {}
  }

  describeFocusNode() {
    for (const name of ["aria-label", "aria-describedby", "aria-invalid"]) {
      const value = this.element.getAttribute(name)
      if (value) this.select.focus_node.setAttribute(name, value)
    }
  }

  remoteSearch() {
    if (!this.searchUrlValue) return {}
    const url = this.searchUrlValue
    return {
      maxItems: this.maxItemsValue || null,
      clearAfterSelect: true,
      searchField: [],
      score: () => () => 1,
      loadThrottle: 300,
      shouldLoad: (query) => query.trim().length > 0,
      load: (query, callback) => {
        this.select.clearOptions()
        fetch(`${url}?query=${encodeURIComponent(query)}`, { headers: { Accept: "application/json" } })
          .then((response) => {
            this.searchFailed = !response.ok
            return response.ok ? response.json() : []
          })
          .then((json) => callback(query === this.select.inputValue() ? categoryOptions(json) : []))
          .catch(() => {
            this.searchFailed = true
            callback()
          })
      }
    }
  }

  plugins() {
    if (this.fixedValue) return []
    if (this.createValue) return ["remove_button"]
    if (this.searchUrlValue) return this.element.multiple ? ["remove_button"] : []
    const removal = this.element.multiple ? "remove_button" : "clear_button"
    return ["dropdown_input", removal]
  }

  renderers() {
    if (this.createValue) return { no_results: null, option: plainOption }
    if (this.searchUrlValue) return this.searchRenderers()
    if (this.colorDotsValue) return this.roleRenderers()
    if (this.prefixValue) return this.prefixRenderers()
    return { option: plainOption }
  }

  searchRenderers() {
    return {
      no_results: (_data, escape) => noResultsHtml({ failed: this.searchFailed, failureText: this.searchFailedValue, escape }),
      option: plainOption
    }
  }

  prefixRenderers() {
    const prefix = this.prefixValue
    const row = (data, escape) => {
      if (!data.value) return `<div>${optionLabel(data, escape)}</div>`
      return `<div><span class="ts-prefix">${escape(prefix)}</span>${optionLabel(data, escape)}</div>`
    }
    return { option: row, item: row }
  }

  roleRenderers() {
    const row = (data, escape) => {
      const dot = data.color ? `<span class="ts-dot" style="background:${escape(data.color)}"></span>` : ""
      const lock = data.reason ? `<span class="ts-lock" title="${escape(data.reason)}">${this.lockIconValue}</span>` : ""
      return `<div title="${data.reason ? escape(data.reason) : ""}">${dot}${optionLabel(data, escape)}${lock}</div>`
    }
    return { option: row, item: row }
  }

  disconnect() {
    this.select?.destroy()
  }
}
