package main

import (
	"log"

	"github.com/Shougo/goda-cmp-ui-native.vim/ext/ui/native"
	"github.com/Shougo/goda-cmp.vim/cmp"
	"github.com/Shougo/goda-skk.vim/cmp/source/skk"
	"github.com/Shougo/goda-skk.vim/cmp/source/skkokuri"
	"github.com/Shougo/goda-skk.vim/engine"
)

func main() {
	p, err := engine.New(engine.Config{
		Dictionaries: []engine.Dictionary{
			engine.NewJisyo("~/.skk/SKK-JISYO.L", ""),
			engine.NewJisyo("~/.skk/SKK-JISYO.jinmei", ""),
			engine.NewJisyo("~/.skk/SKK-JISYO.geo", ""),
			engine.NewJisyo("~/.skk/SKK-JISYO.station", ""),
			engine.NewJisyo("~/.skk/SKK-JISYO.propernoun", ""),
		},
		UserDictionary:          "~/.skk/goda-skk/jisyo",
		RegisterConvertResult:   true,
		KeepState:               true,
		EggLikeNewline:          true,
		ImmediatelyOkuriConvert: new(true),
		Keymaps: map[string]map[string]string{
			"henkan": {
				"<bs>": "henkanBackward",
				"X":    "",
			},
		},
	})
	if err != nil {
		log.Fatal(err)
	}

	b := cmp.New()
	b.AddUI(native.New())
	b.AddSource(skk.New(p))
	b.AddSource(skkokuri.New(p))
	b.PatchGlobal(cmp.Config{
		UI:           "native",
		AutoComplete: new(false),
		Sources:      []string{"skk", "skkokuri"},
		SourceOptions: map[string]cmp.SourceOption{
			"skk": {
				Mark:                  "skk",
				Matchers:              []string{},
				Sorters:               []string{},
				IsVolatile:            new(true),
				MinAutoCompleteLength: new(2),
			},
			"skkokuri": {
				Mark:                  "skk*",
				Matchers:              []string{},
				Sorters:               []string{},
				IsVolatile:            new(true),
				MinAutoCompleteLength: new(2),
			},
		},
		SourceParams: map[string]cmp.Params{
			"skk":      {"showReading": true},
			"skkokuri": {"showReading": true},
		},
	})
	b.Main(p)
}
