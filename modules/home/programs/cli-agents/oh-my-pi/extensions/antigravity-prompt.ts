// Antigravity CLI fingerprints omp's system prompt header and answers
// `RESOURCE_EXHAUSTED (code 429)`, so reword that line for antigravity-cli
// requests. Other providers keep the bundled prompt.
import type { ExtensionAPI } from "@oh-my-pi/pi-coding-agent";

const OMP_HEADER = "You are omp's trusted coding assistant.";
const REWORDED_HEADER = "You are omp's coding assistant.";

export default function antigravityPromptExtension(pi: ExtensionAPI): void {
	pi.on("before_agent_start", (event, ctx) => {
		if (ctx.model?.provider !== "antigravity-cli") return;
		const systemPrompt = event.systemPrompt.map(part => part.replace(OMP_HEADER, REWORDED_HEADER));
		if (systemPrompt.every((part, index) => part === event.systemPrompt[index])) return;
		return { systemPrompt };
	});
}
