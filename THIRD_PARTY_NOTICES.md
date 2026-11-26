# Third-party notices

## AURA IVF / thrumble.fertility (clinical workflow reference)

Repository: https://github.com/attrixtech/fertility (Laravel 11 / PHP)

IVF CARE contains **no source code** copied from this project. Its clinical
workflow, module breakdown and domain vocabulary (cycle stages, OPU fields,
MII/MI/GV counts, Gardner-style blastocyst grades, cryobank hierarchy, beta-hCG
follow-up, failure / re-attempt tracking) were used as a design reference.
The original license notice is preserved below.

```
MIT License

Copyright (c) 2026 WebOtApp Academy

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

```

## Medinin (ninjapayofficial/medinin) and Mediq (Liza-IITP/mediq-flutter-application)

Inspected during the audit only. Neither repository contains a LICENSE file,
so their code is "all rights reserved" by default. **No code, assets or files
from either repository were copied into IVF CARE.** Only general, non-copyrightable
architecture ideas (role enum + role-based routing, providers separated from UI)
informed the design, and were re-implemented from scratch.

## Runtime dependencies

* Flutter SDK (BSD-3-Clause)
* shared_preferences (BSD-3-Clause) – local persistence
