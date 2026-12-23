-- Pandoc Lua filter for D&D 5e output (rpgtex/DND-5e-LaTeX-Template)

local function escape_latex(str)
  local replacements = {
    ["\\"] = "\\textbackslash{}",
    ["&"] = "\\&",
    ["%"] = "\\%",
    ["$"] = "\\$",
    ["#"] = "\\#",
    ["_"] = "\\_",
    ["{"] = "\\{",
    ["}"] = "\\}",
    ["~"] = "\\textasciitilde{}",
    ["^"] = "\\textasciicircum{}",
  }
  return (str:gsub("[\\&%%$#_{}~^]", replacements))
end

local function extract_title_from_content(el)
  local title_text = el.attributes["title"] or el.attributes["name"]
  if title_text and title_text ~= "" then
    return title_text, el.content
  end

  if #el.content > 0 and el.content[1].t == "Header" then
    local header_str = pandoc.utils.stringify(el.content[1])
    local remaining = {}
    for i = 2, #el.content do
      table.insert(remaining, el.content[i])
    end
    return header_str, remaining
  end

  return "", el.content
end

local function make_heading(el)
  local title_text = el.attributes["title"] or el.attributes["name"]
  if not title_text or title_text == "" then
    return
  end

  local has_header = false
  for _, blk in ipairs(el.content) do
    if blk.t == "Header" then
      has_header = true
      break
    end
  end

  if not has_header then
    local level = el.classes:includes("monster") and 3 or 4
    table.insert(el.content, 1, pandoc.Header(level, { pandoc.Str(title_text) }))
  end
end

local function cell_to_latex(cell)
  local doc = pandoc.Pandoc(cell.contents)
  local raw = pandoc.write(doc, "latex")
  raw = raw:gsub("^%s+", ""):gsub("%s+$", "")
  raw = raw:gsub("\n+", " ")
  return raw
end

local function col_spec_from_aligns(colspecs, use_tabularx)
  local parts = {}
  local last_idx = #colspecs
  for idx, spec in ipairs(colspecs) do
    local align = spec[1]
    if use_tabularx and idx == 2 and last_idx >= 2 then
      table.insert(parts, "X")
    elseif align == pandoc.AlignLeft then
      table.insert(parts, "l")
    elseif align == pandoc.AlignRight then
      table.insert(parts, "r")
    elseif align == pandoc.AlignCenter then
      table.insert(parts, "c")
    else
      table.insert(parts, use_tabularx and "X" or "l")
    end
  end
  return table.concat(parts, "")
end

local function render_tabular(tbl)
  local spec = col_spec_from_aligns(tbl.colspecs, false)
  local lines = {}
  table.insert(lines, "\\begin{tabular}{" .. spec .. "}")
  table.insert(lines, "\\toprule")

  if tbl.head and tbl.head.rows and #tbl.head.rows > 0 then
    for _, row in ipairs(tbl.head.rows) do
      local cells = {}
      for _, cell in ipairs(row.cells) do
        table.insert(cells, cell_to_latex(cell))
      end
      table.insert(lines, table.concat(cells, " & ") .. " \\\\")
    end
    table.insert(lines, "\\midrule")
  end

  for _, body in ipairs(tbl.bodies) do
    if body.body then
      for _, row in ipairs(body.body) do
        local cells = {}
        for _, cell in ipairs(row.cells) do
          table.insert(cells, cell_to_latex(cell))
        end
        table.insert(lines, table.concat(cells, " & ") .. " \\\\")
      end
    end
  end

  table.insert(lines, "\\bottomrule")
  table.insert(lines, "\\end{tabular}")

  return pandoc.RawBlock("latex", table.concat(lines, "\n"))
end

local function render_dnd_table(tbl, title_text)
  local spec = col_spec_from_aligns(tbl.colspecs, true)
  local lines = {}
  local opts = ""
  if title_text and title_text ~= "" then
    opts = "[header=" .. escape_latex(title_text) .. "]"
  end
  table.insert(lines, "\\begin{DndTable}" .. opts .. "{" .. spec .. "}")

  if tbl.head and tbl.head.rows and #tbl.head.rows > 0 then
    for _, row in ipairs(tbl.head.rows) do
      local cells = {}
      for _, cell in ipairs(row.cells) do
        table.insert(cells, cell_to_latex(cell))
      end
      table.insert(lines, table.concat(cells, " & ") .. " \\\\")
    end
  end

  for _, body in ipairs(tbl.bodies) do
    if body.body then
      for _, row in ipairs(body.body) do
        local cells = {}
        for _, cell in ipairs(row.cells) do
          table.insert(cells, cell_to_latex(cell))
        end
        table.insert(lines, table.concat(cells, " & ") .. " \\\\")
      end
    end
  end

  table.insert(lines, "\\end{DndTable}")
  return pandoc.RawBlock("latex", table.concat(lines, "\n"))
end

local function on_table(tbl)
  if not (FORMAT:match("latex") or FORMAT:match("pdf")) then
    return tbl
  end
  return render_tabular(tbl)
end

local function on_div(el)
  if not (FORMAT:match("latex") or FORMAT:match("pdf")) then
    make_heading(el)
    return el
  end

  local title_text, content_blocks = extract_title_from_content(el)
  local safe_title = escape_latex(title_text)

  if el.classes:includes("readaloud") then
    local out = { pandoc.RawBlock("latex", "\\begin{DndReadAloud}") }
    for _, blk in ipairs(content_blocks) do
      table.insert(out, blk)
    end
    table.insert(out, pandoc.RawBlock("latex", "\\end{DndReadAloud}"))
    return out
  end

  if el.classes:includes("paperbox") or el.classes:includes("sidebar") then
    local out = { pandoc.RawBlock("latex", "\\begin{DndSidebar}{" .. safe_title .. "}") }
    for _, blk in ipairs(content_blocks) do
      table.insert(out, blk)
    end
    table.insert(out, pandoc.RawBlock("latex", "\\end{DndSidebar}"))
    return out
  end

  if el.classes:includes("commentbox") or el.classes:includes("comment") then
    local out = { pandoc.RawBlock("latex", "\\begin{DndComment}{" .. safe_title .. "}") }
    for _, blk in ipairs(content_blocks) do
      table.insert(out, blk)
    end
    table.insert(out, pandoc.RawBlock("latex", "\\end{DndComment}"))
    return out
  end

  if el.classes:includes("monster") then
    local monster_name = safe_title ~= "" and safe_title or "Monster"
    local is_wide = el.classes:includes("wide") or el.attributes["wide"] == "true"
    local open_cmd = is_wide
      and ("\\begin{DndMonster}[float*=b,width=\\textwidth + 8pt]{" .. monster_name .. "}\n\\begin{multicols}{2}")
      or ("\\begin{DndMonster}{" .. monster_name .. "}")
    local close_cmd = is_wide
      and "\\end{multicols}\n\\end{DndMonster}"
      or "\\end{DndMonster}"

    local out = { pandoc.RawBlock("latex", open_cmd) }
    for _, blk in ipairs(content_blocks) do
      if blk.t == "Table" then
        table.insert(out, render_tabular(blk))
      else
        table.insert(out, blk)
      end
    end
    table.insert(out, pandoc.RawBlock("latex", close_cmd))
    return out
  end

  if el.classes:includes("spell") then
    local spell_name = safe_title ~= "" and safe_title or "Spell"
    local out = { pandoc.RawBlock("latex", "\\begin{DndComment}{" .. spell_name .. "}") }
    for _, blk in ipairs(content_blocks) do
      table.insert(out, blk)
    end
    table.insert(out, pandoc.RawBlock("latex", "\\end{DndComment}"))
    return out
  end

  if el.classes:includes("dndtable") then
    local out = {}
    for _, blk in ipairs(content_blocks) do
      if blk.t == "Table" then
        table.insert(out, render_dnd_table(blk, title_text))
      else
        table.insert(out, blk)
      end
    end
    return out
  end

  return el
end

local function on_raw_block(el)
  if el.format == "tex" and el.text:match("\\pagebreak") then
    if FORMAT:match("html") then
      return pandoc.RawBlock("html", "<div style=\"page-break-after: always;\"></div>")
    end
  end
  return el
end

local function on_link(el)
  if FORMAT:match("html") and el.target:match("%.md$") then
    el.target = el.target:gsub("%.md$", ".html")
  end
  return el
end

return {
  { Div = on_div, RawBlock = on_raw_block, Link = on_link },
  { Table = on_table },
}
