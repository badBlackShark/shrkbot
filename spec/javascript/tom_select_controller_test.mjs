import { test, afterEach } from "node:test"
import assert from "node:assert/strict"
import { installDom } from "./support/dom.mjs"

installDom()

const { Application } = await import("@hotwired/stimulus")
const { default: TomSelectController } = await import("../../app/javascript/controllers/tom_select_controller.js")

const application = Application.start()
application.register("tom-select", TomSelectController)

async function connect(attributes = "") {
  document.body.innerHTML = `<select data-controller="tom-select" ${attributes}><option value="a">A</option><option value="b">B</option></select>`
  const element = document.querySelector("select")
  await new Promise((resolve) => setTimeout(resolve, 0))
  return application.getControllerForElementAndIdentifier(element, "tom-select").select
}

afterEach(async () => {
  document.body.innerHTML = ""
  await new Promise((resolve) => setTimeout(resolve, 0))
})

test("a single select keeps only its latest pick", async () => {
  const select = await connect()
  select.addItem("a")
  select.addItem("b")

  assert.deepEqual(select.items, ["b"])
})

test("a multiple select keeps every pick", async () => {
  const select = await connect("multiple")
  select.addItem("a")
  select.addItem("b")

  assert.deepEqual(select.items, ["a", "b"])
})

test("the focus node carries the label, the error and its message", async () => {
  const select = await connect('aria-label="Category" aria-invalid="true" aria-describedby="problem"')

  assert.deepEqual(
    ["aria-label", "aria-invalid", "aria-describedby"].map((name) => select.focus_node.getAttribute(name)),
    ["Category", "true", "problem"]
  )
})

test("a create field with a space delimiter adds the typed entry when space is pressed", async () => {
  const select = await connect('multiple data-tom-select-create-value="true" data-tom-select-delimiter-value=" "')
  select.setTextboxValue("some_streamer")
  const space = new KeyboardEvent("keypress", { key: " ", bubbles: true })
  Object.defineProperty(space, "keyCode", { value: 32 })
  select.control_input.dispatchEvent(space)

  assert.deepEqual(select.items, ["some_streamer"])
})

test("a single search select shows its pick as plain text, with no remove button", async () => {
  const select = await connect('data-tom-select-search-url-value="/search"')

  assert.equal(select.wrapper.classList.contains("plugin-remove_button"), false)
})

test("a multiple search select gives each pick a remove button", async () => {
  const select = await connect('multiple data-tom-select-search-url-value="/search"')

  assert.equal(select.wrapper.classList.contains("plugin-remove_button"), true)
})

test("an option keeps its label in one inline element, so highlighting can't drop the spaces between words", async () => {
  const select = await connect()
  select.refreshOptions(false)

  assert.deepEqual([...select.getOption("a").children].map((child) => [child.tagName, child.textContent]), [["SPAN", "A"]])
})

test("a select that submits on pick sends its form with the picked value", async () => {
  document.body.innerHTML = '<form><select data-controller="tom-select" data-tom-select-submit-on-pick-value="true"><option value="">-</option><option value="a">A</option></select></form>'
  const sent = []
  document.querySelector("form").addEventListener("submit", (event) => {
    event.preventDefault()
    sent.push(document.querySelector("select").value)
  })
  await new Promise((resolve) => setTimeout(resolve, 0))
  const select = application.getControllerForElementAndIdentifier(document.querySelector("select"), "tom-select").select
  select.addItem("a")

  assert.deepEqual(sent, ["a"])
})
