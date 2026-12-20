# Target hardware

- CPU: Intel Core i7-4790S, Haswell, x86_64.
- Intel integrated graphics: PCI 8086:0412, rev 06, i915.
- AMD Lexa PRO: PCI 1002:699f, rev c7, amdgpu.
- RAM: 15 GiB reported.
- Storage: 450 G total, 313 G free at initial report.

Use standard Fedora kernel, firmware and Intel microcode. Verify legacy Intel i965 VA-API support and AMD Mesa acceleration. Do not globally force a VA-API driver. Confirm monitor connection, GPU selection and actual codec support using hardware tests. No NVIDIA-specific stack required. Retain standard firmware unless there is a justified reason to remove it.
