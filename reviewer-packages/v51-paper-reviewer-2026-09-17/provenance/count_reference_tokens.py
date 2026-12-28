import pathlib, tiktoken
root = pathlib.Path(__file__).resolve().parents[1]
enc = tiktoken.encoding_for_model("gpt-5-mini")
print("tiktoken", tiktoken.__version__, "encoding", enc.name)
for f in ['frozen-inputs/skill/arch-programming/references/Arch_AI_Reference_Card.md', 'frozen-inputs/skill/arch-programming/references/ARCH_HDL_Specification.md', 'frozen-inputs/skill/arch-programming/SKILL.md', 'frozen-inputs/stack/VerilogCodingStyle.md']:
    print(f, len(enc.encode((root / f).read_text())))
