extends Control

func _ready():
	var paper:=ColorRect.new()
	paper.color=Color(.018,.037,.024,.86)
	paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(paper)
	var sheet:=ColorRect.new()
	sheet.position=Vector2(312,32)
	sheet.size=Vector2(656,613)
	sheet.color=Color("e0cea3")
	add_child(sheet)
	var ml:=SystemFont.new()
	ml.font_names=["Nirmala UI","Kartika","Noto Sans Malayalam"]
	var serif:=SystemFont.new()
	serif.font_names=["Georgia","Times New Roman"]
	line("THE   HIGH RANGE   POST",52,36,serif)
	line("KOTTAYAM      /      FRIDAY,  16 JULY 2004       /       VOL.  18       /       Rs.  2",108,13,serif)
	line("വനത്തിനുള്ളിൽ അജ്ഞാത ശബ്ദം",148,30,ml,"89271e")
	line("രാത്രിയിൽ പുഴ കടക്കരുതെന്ന് നാട്ടുകാർ",209,22,ml)
	line("Strange calls in the forest",276,32,serif)
	column("KOTTAYAM, JULY 15\n\nRubber tappers returning home at dusk say they heard a child calling from the opposite bank. When they called back, the same words came from behind them.",345,341,serif)
	column("One worker left a bottle by the river to catch fireflies. He says the insects went dark just before a figure ran between the trees.\n\nVillagers advise against crossing the river at night.",655,341,serif)
	line("LOCAL NEWS      /      MONSOON EDITION      /      PAGE  1",593,14,serif,"89271e")
	for y in [100,135,263,324,576]:
		rule(336,y,608,2)
	rule(640,338,1,212)
	line("E   /   Esc     Put down newspaper",663,18,ml,"fff0c2")

func rule(x,y,width,height):
	var bar:=ColorRect.new()
	bar.position=Vector2(x,y)
	bar.size=Vector2(width,height)
	bar.color=Color("4a3629")
	add_child(bar)

func column(value,x,y,font):
	var label=line(value,y,17,font)
	label.position.x=x
	label.set_deferred("size",Vector2(274,217))
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func line(value,y,pt,font,tint:="2b2217"):
	var label:=Label.new()
	add_child(label)
	label.position=Vector2(316,y)
	label.size.x=648
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",pt)
	label.add_theme_color_override("font_color",Color(tint))
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.text=value
	return label
