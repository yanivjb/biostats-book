-- Custom chapter boxes extend into the right page column by default.
-- Add .column-body for normal text width; explicit column classes win.
local boxes = {
  note=true, tutor=true, protip=true, fyi=true, exercises=true,
  learnmore=true, glossary=true, packages=true, functions=true,
  warning=true, motivation=true, probtheory=true
}
function Div(el)
  if not quarto.doc.is_format('html') then return nil end
  local is_box = false
  for _, class in ipairs(el.classes) do
    if class:match('^column%-') then return nil end
    if boxes[class] then is_box = true end
  end
  if is_box then
    el.classes:insert('column-page-right')
    return el
  end
end
