-- Настраиваемые цвета: стандартные значения, наборы (в том числе для дальтоников) и сброс.
-- Подключается дважды: из _data (меню строится по DEFAULTS) и из основного скрипта.
-- Настройка цвета хранится как { a, r, g, b } (виджет DMF "color" без прозрачности: меняются только r, g, b);
-- прозрачность каждой детали задаёт код, из настройки берём только RGB.

local Colors = {}

-- порядок = порядок в меню
Colors.IDS = {
	"color_horde",
	"color_elite",
	"color_special",
	"color_boss",
	"color_boss_weakened",
	"color_boss_empowered",
	"color_toughness",
	"color_ghost",
	"color_background",
	"color_outline",
	"color_damage_normal",
	"color_damage_weakspot",
	"color_damage_crit",
	"color_health_number",
	"color_name",
}

-- RGB
local STANDARD = {
	color_horde = { 200, 40, 40 },
	color_elite = { 230, 70, 40 },
	color_special = { 200, 80, 220 },
	color_boss = { 240, 110, 30 },
	color_boss_weakened = { 150, 190, 130 },
	color_boss_empowered = { 190, 90, 255 },
	color_toughness = { 110, 190, 255 },
	color_ghost = { 240, 200, 200 },
	color_background = { 20, 20, 20 },
	color_outline = { 0, 0, 0 },
	color_damage_normal = { 255, 255, 255 },
	color_damage_weakspot = { 255, 220, 60 },
	color_damage_crit = { 255, 140, 30 },
	color_health_number = { 255, 255, 255 },
	color_name = { 255, 255, 255 },
}

Colors.DEFAULTS = STANDARD

-- Наборы меняют только перечисленные цвета, остальные берут из стандартного.
-- Цвета для дальтоников — из палитры Okabe–Ito (различима при всех основных видах дальтонизма).
Colors.SCHEMES = {
	standard = {},
	-- протанопия и дейтеранопия: красный и зелёный неразличимы — оранжевый, голубой, жёлтый, пурпурный
	red_green = {
		color_horde = { 230, 159, 0 },
		color_elite = { 86, 180, 233 },
		color_special = { 240, 228, 66 },
		color_boss = { 204, 121, 167 },
		color_boss_weakened = { 150, 150, 150 },
		color_boss_empowered = { 0, 114, 178 },
		color_ghost = { 255, 255, 255 },
		color_damage_weakspot = { 240, 228, 66 },
		color_damage_crit = { 86, 180, 233 },
	},
	-- тританопия: синий и жёлтый неразличимы — красный, бирюзовый, розовый, белый
	blue_yellow = {
		color_horde = { 213, 50, 50 },
		color_elite = { 0, 170, 170 },
		color_special = { 255, 130, 190 },
		color_boss = { 235, 235, 235 },
		color_boss_weakened = { 130, 130, 130 },
		color_boss_empowered = { 150, 0, 60 },
		color_toughness = { 0, 200, 200 },
		color_ghost = { 255, 255, 255 },
		color_damage_weakspot = { 0, 210, 210 },
		color_damage_crit = { 255, 80, 80 },
	},
	-- высокий контраст: чистые яркие цвета на чёрном
	high_contrast = {
		color_horde = { 255, 40, 40 },
		color_elite = { 255, 255, 0 },
		color_special = { 0, 255, 255 },
		color_boss = { 255, 0, 255 },
		color_boss_weakened = { 150, 255, 150 },
		color_boss_empowered = { 180, 120, 255 },
		color_toughness = { 80, 160, 255 },
		color_ghost = { 255, 255, 255 },
		color_background = { 0, 0, 0 },
		color_outline = { 0, 0, 0 },
		color_damage_weakspot = { 255, 255, 0 },
		color_damage_crit = { 255, 90, 0 },
	},
}

function Colors.default_setting(id)
	local rgb = STANDARD[id]

	return { 255, rgb[1], rgb[2], rgb[3] }
end

local function _channel(value, fallback)
	value = tonumber(value)

	if not value then
		return fallback
	end

	return math.floor(math.min(math.max(value, 0), 255) + 0.5)
end

-- RGB цвета из настройки; испорченное или пустое значение — стандартный цвет
function Colors.rgb(mod, id)
	local default = STANDARD[id]
	local value = mod:get(id)

	if type(value) ~= "table" then
		return { default[1], default[2], default[3] }
	end

	return {
		_channel(value[2], default[1]),
		_channel(value[3], default[2]),
		_channel(value[4], default[3]),
	}
end

-- все цвета из настроек: id -> { r, g, b }
function Colors.read(mod)
	local result = {}

	for _, id in ipairs(Colors.IDS) do
		result[id] = Colors.rgb(mod, id)
	end

	return result
end

function Colors.apply_scheme(mod, scheme_id)
	local scheme = Colors.SCHEMES[scheme_id]

	if not scheme then
		return false
	end

	for _, id in ipairs(Colors.IDS) do
		local rgb = scheme[id] or STANDARD[id]

		mod:set(id, { 255, rgb[1], rgb[2], rgb[3] })
	end

	return true
end

-- Есть ли в установленном DMF палитра цвета и кнопка. В старых версиях виджетов "color" и "button" нет,
-- и неизвестный тип ломает всё меню мода — тогда остаётся только выбор набора цветов списком.
local _picker_supported = nil

function Colors.picker_supported()
	if _picker_supported ~= nil then
		return _picker_supported
	end

	local ok, dmf = pcall(get_mod, "DMF")
	local source = nil

	if ok and type(dmf) == "table" and type(dmf.io_read_content) == "function" then
		local read_ok, content = pcall(dmf.io_read_content, dmf, "dmf/scripts/mods/dmf/modules/core/options", "lua")

		source = read_ok and type(content) == "string" and content or nil
	end

	_picker_supported = source ~= nil
		and string.find(source, "initialize_color_data", 1, true) ~= nil
		and string.find(source, "initialize_button_data", 1, true) ~= nil

	return _picker_supported
end

return Colors
