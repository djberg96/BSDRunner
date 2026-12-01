# Inkling 2 Mini and Vulkan in a FreeBSD jail: experiment notes

This is an **in-progress experiment**, not a validated installation guide. It
follows [Running AI Securely in a FreeBSD Jail](secure-ai-in-a-freebsd-jail.md)
and retains Pi as the coding agent. The earlier written guide identifies its
tested model as `gemma4:latest`; it does not document a Qwen benchmark.

## Host preflight, November 30, 2026

- FreeBSD 15.1-RELEASE-p7, amd64; Blackship 0.6.2; RCTL enabled.
- 34,012,651,520 bytes of physical memory (about 31.7 GiB). The Intel Iris Xe
  integrated GPU shares system memory with the host.
- Host `vulkaninfo --summary` reports the Intel GPU using Mesa 26.2.2 and also
  reports llvmpipe, a software implementation. A software device is not proof
  of GPU offload.
- `/dev/dri/renderD128` points to `/dev/drm/128`, owned by `root:video` with
  mode `0660`. Device visibility and access must be tested inside the jail as
  the inference service user. Exposing a DRM device gives jail processes access
  to additional host kernel driver interfaces.
- No jail was running and `/usr/local/etc/blackship-ai` was absent during this
  preflight. The first guide's installation cannot be assumed to exist here.

## Runtime choice

Ollama's [0.40.17 release notes](https://github.com/ollama/ollama/releases/tag/v0.40.17)
state that its Inkling 2 Mini support in that release is Apple silicon only.
The host package repository offered 0.40.17 during this preflight, so simply
changing the model name and enabling Vulkan is not an established path.

An alternative is a recent [llama.cpp](https://github.com/ggml-org/llama.cpp/pull/32694)
with Vulkan, its OpenAI-compatible server bound to jail loopback, and Pi using
an `openai-completions` provider. The [ggml-org model card](https://huggingface.co/ggml-org/Inkling-2-Mini-GGUF)
lists an IQ4_NL GGUF at 17.6 GB, before context, runtime, and host memory;
start with a small context and check actual memory use. Model and runtime
versions, template, tool calls, GPU offload, and answer quality still need
end-to-end validation. Do not infer support for a specific GGUF from the
model name alone.

The host package repository reported llama-cpp 12181, older than the upstream
Inkling 2 Mini implementation. A source configuration at llama.cpp commit
`db503b89fd11c25da678f22c029c3872f8ce1509` found the Vulkan backend after
installing SPIRV-Headers commit `f6f78c717057ac7f5f3ea021f3f962aaf9d4da7e`
into a temporary prefix. The host build of `llama-server` and `llama-cli`
completed, and `llama-server --list-devices` identified the Intel GPU as
`Vulkan0`. This does not establish jail access or successful inference.
The IQ4_NL GGUF was downloaded to `/tmp/bsdrunner-inkling-IQ4_NL.gguf`;
its SHA-256, `cbdf3fa9dc50a4124977980f37da4f1fa764b0cfe800d275cd43d26ce2a81af4`,
matches the model repository's linked file hash. Temporary files may be removed
by the system.

## Jail experiment

On this host, a blank Blackship jail with a 24 GiB resident-memory ceiling,
four CPU cores and a 512-process ceiling was used for an initial test. The
verified model and a Vulkan-enabled llama.cpp build were copied into the jail.
The unprivileged `ai` user was added to the host-compatible `video` group.

Exposing the Intel render node alone was not enough for Vulkan discovery.
Tracing showed the Intel driver also attempted to open `/dev/pci`. During a
temporary test with that device exposed, llama.cpp listed the Intel Iris Xe as
`Vulkan0`. `/dev/pci` was hidden again after each test. Exposing it gives the
jail additional access to host PCI interfaces; this is a materially broader
trust boundary than exposing a render node alone. These device changes were
temporary and are not a restart-persistent configuration.

An attempt with four GPU layers and a 2,048-token context failed to allocate
a Vulkan compute buffer. A second run with one requested GPU layer, a
1,024-token context, batch size 64 and microbatch size 32 loaded the IQ4_NL
model and produced reasoning text, reporting prompt processing at 8.8 tokens/s
and generation at 4.0 tokens/s. The captured excerpt did not include the
offload log or a completed answer, so it does not establish actual offload or a
successful agent task. The host became extremely slow and VS Code crashed.
Afterward no llama process remained; swap usage was approximately 1.5 GiB out
of 2 GiB. This configuration is not suitable for normal interactive use on
this host without further memory and workload testing.

Repeating the same one-layer test with the jail limit reduced to 20 GiB also
produced output, but VS Code needed to be restarted. The requested llama-cli
log file was empty, so this run did not confirm GPU offload either. After the
process exited, the host's 2 GiB swap was effectively full. PCI access was
hidden again. Reducing the jail limit did not resolve the desktop disruption.

## Validation still required

1. Build the chosen version in a controlled jail build environment, with its
   Vulkan and Mesa dependencies. Verify the inference service's device list.
2. Configure a dedicated devfs ruleset with only the required render device,
   preserving the standard jail devices. Verify that access works as the
   inference service user and that unnecessary DRM devices remain hidden.
3. Provision a compatible GGUF without exposing source during download; close
   egress and verify it is closed before mounting or accessing the repository.
4. Bind the server to jail loopback, configure Pi for the same model ID and
   context, and test both normal chat and an actual Pi tool call against a
   read-only test repository.
5. Record offloaded layers and backend from runtime logs, CPU and GPU runs,
   prompt and generation throughput, memory use, and failure modes. Compare
   equivalent prompts and context sizes; Intel device enumeration alone is not
   evidence of acceleration. Confirm the system stays responsive under load.

Keep the existing isolation checks for no published port, resource limits,
read-only source, and offline runtime. This experiment expands the trusted
surface to include the host GPU driver and requires a separate assessment of
that tradeoff.
