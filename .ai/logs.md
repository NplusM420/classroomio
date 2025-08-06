PS D:\Clients\AI Layer Labs\Demos\ActInc\classroomio> pnpm run build

> classroomio@0.1.1 build D:\Clients\AI Layer Labs\Demos\ActInc\classroomio
> turbo run build

╭──────────────────────────────────────────────────────────────────────╮
│                                                                      │
│                  Update available v1.13.4 ≫ v2.5.5                   │
│    Changelog: https://github.com/vercel/turbo/releases/tag/v2.5.5    │
│           Run "npx @turbo/codemod@latest update" to update           │
│                                                                      │
│        Follow @turborepo for updates: https://x.com/turborepo        │
╰──────────────────────────────────────────────────────────────────────╯
• Packages in scope: @classroomio/course-app, api, backend, classroomio-com, course-app, courseapp, docs, homeschoolio, shared, tsconfig
• Running build in 10 packages
• Remote caching disabled
homeschoolio:build: cache miss, executing 1b4dc7fc7e3c827f
docs:build: cache miss, executing 1334d26e0b0ba3f3
classroomio-com:build: cache miss, executing 555a913a20c1a814
backend:build: cache miss, executing a25726fa3454d605
@classroomio/course-app:build: cache miss, executing 14119a6ff910a062
course-app:build: cache miss, executing ed464a6b15a96e5e
courseapp:build: cache miss, executing 9042ad8508fa1042
courseapp:build: 
courseapp:build: > courseapp@0.0.1 build D:\Clients\AI Layer Labs\Demos\ActInc\classroomio\packages\course-app\src\template
courseapp:build: > vite build
courseapp:build: 
backend:build: 
backend:build: > backend@0.0.1 build D:\Clients\AI Layer Labs\Demos\ActInc\classroomio\apps\backend
backend:build: > tsc && tsc-alias
backend:build: 
@classroomio/course-app:build: 
@classroomio/course-app:build: > @classroomio/course-app@0.0.16 build D:\Clients\AI Layer Labs\Demos\ActInc\classroomio\packages\course-app
@classroomio/course-app:build: > vite build && node scripts/postbuild.js
@classroomio/course-app:build: 
course-app:build: 
course-app:build: > course-app@0.0.1 build D:\Clients\AI Layer Labs\Demos\ActInc\classroomio\apps\course-app
course-app:build: > vite build
course-app:build: 
homeschoolio:build: 
homeschoolio:build: > homeschoolio@1.0.0 build D:\Clients\AI Layer Labs\Demos\ActInc\classroomio\apps\dashboard
homeschoolio:build: > vite build
homeschoolio:build: 
classroomio-com:build: 
classroomio-com:build: > classroomio-com@0.0.1 build D:\Clients\AI Layer Labs\Demos\ActInc\classroomio\apps\classroomio-com
classroomio-com:build: > vite build
classroomio-com:build: 
docs:build: 
docs:build: > docs@0.0.1 build D:\Clients\AI Layer Labs\Demos\ActInc\classroomio\apps\docs
docs:build: > next build
docs:build: 
course-app:build: ▲ [WARNING] Cannot find base config file "./.svelte-kit/tsconfig.json" [tsconfig.json]
course-app:build: 
course-app:build:     tsconfig.json:2:13:
course-app:build:       2 │   "extends": "./.svelte-kit/tsconfig.json",
course-app:build:         ╵              ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
course-app:build: 
courseapp:build: ▲ [WARNING] Cannot find base config file "./.svelte-kit/tsconfig.json" [tsconfig.json]
courseapp:build: 
courseapp:build:     tsconfig.json:2:13:
courseapp:build:       2 │   "extends": "./.svelte-kit/tsconfig.json",
courseapp:build:         ╵              ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
courseapp:build: 
@classroomio/course-app:build: vite v5.4.19 building for production...
@classroomio/course-app:build: transforming...
@classroomio/course-app:build: ✓ 5 modules transformed.
@classroomio/course-app:build: rendering chunks...
@classroomio/course-app:build: computing gzip size...
@classroomio/course-app:build: dist/create-template.js  4.12 kB │ gzip: 1.63 kB
@classroomio/course-app:build: ✓ built in 4.05s
course-app:build: vite v6.3.5 building SSR bundle for production...
course-app:build: transforming...
classroomio-com:build: vite v5.4.19 building SSR bundle for production...
classroomio-com:build: transforming...
courseapp:build: vite v5.4.19 building SSR bundle for production...
courseapp:build: transforming...
homeschoolio:build: 
homeschoolio:build: vite v4.5.14 building SSR bundle for production...
homeschoolio:build: transforming...
homeschoolio:build: ✓ 28 modules transformed.
homeschoolio:build: ✓ built in 1.01s
homeschoolio:build: [vite]: Rollup failed to resolve import "shared/src/plans/constants" from "D:/Clients/AI Layer Labs/Demos/ActInc/classroomio/apps/dashboard/src/routes/org/[slug]/audience/+page.svelte".
homeschoolio:build: This is most likely unintended because it can break your application at runtime.
homeschoolio:build: If you do want to externalize this module explicitly add it to
homeschoolio:build: `build.rollupOptions.external`
homeschoolio:build: error during build:
homeschoolio:build: Error: [vite]: Rollup failed to resolve import "shared/src/plans/constants" from "D:/Clients/AI Layer Labs/Demos/ActInc/classroomio/apps/dashboard/src/routes/org/[slug]/audience/+page.svelte".
homeschoolio:build: This is most likely unintended because it can break your application at runtime.
homeschoolio:build: If you do want to externalize this module explicitly add it to
homeschoolio:build: `build.rollupOptions.external`
homeschoolio:build:     at viteWarn (file:///D:/Clients/AI%20Layer%20Labs/Demos/ActInc/classroomio/node_modules/.pnpm/vite@4.5.14_@types+node@24.0.1_sass@1.89.2/node_modules/vite/dist/node/chunks/dep-827b23df.js:48272:27)
homeschoolio:build:     at onRollupWarning (file:///D:/Clients/AI%20Layer%20Labs/Demos/ActInc/classroomio/node_modules/.pnpm/vite@4.5.14_@types+node@24.0.1_sass@1.89.2/node_modules/vite/dist/node/chunks/dep-827b23df.js:48304:9)
homeschoolio:build:     at onwarn (file:///D:/Clients/AI%20Layer%20Labs/Demos/ActInc/classroomio/node_modules/.pnpm/vite@4.5.14_@types+node@24.0.1_sass@1.89.2/node_modules/vite/dist/node/chunks/dep-827b23df.js:48032:13)
homeschoolio:build:     at file:///D:/Clients/AI%20Layer%20Labs/Demos/ActInc/classroomio/node_modules/.pnpm/rollup@3.29.5/node_modules/rollup/dist/es/shared/node-entry.js:24276:13
homeschoolio:build:     at Object.logger [as onLog] (file:///D:/Clients/AI%20Layer%20Labs/Demos/ActInc/classroomio/node_modules/.pnpm/rollup@3.29.5/node_modules/rollup/dist/es/shared/node-entry.js:25950:9)
homeschoolio:build:     at ModuleLoader.handleInvalidResolvedId (file:///D:/Clients/AI%20Layer%20Labs/Demos/ActInc/classroomio/node_modules/.pnpm/rollup@3.29.5/node_modules/rollup/dist/es/shared/node-entry.js:24862:26)
homeschoolio:build:     at file:///D:/Clients/AI%20Layer%20Labs/Demos/ActInc/classroomio/node_modules/.pnpm/rollup@3.29.5/node_modules/rollup/dist/es/shared/node-entry.js:24822:26
homeschoolio:build:  ELIFECYCLE  Command failed with exit code 1.
homeschoolio:build: ERROR: command finished with error: command (D:\Clients\AI Layer Labs\Demos\ActInc\classroomio\apps\dashboard) C:\Users\namas\AppData\Roaming\npm\pnpm.cmd run build exited (1)
homeschoolio#build: command (D:\Clients\AI Layer Labs\Demos\ActInc\classroomio\apps\dashboard) C:\Users\namas\AppData\Roaming\npm\pnpm.cmd run build exited (1)

 Tasks:    1 successful, 7 total
Cached:    0 cached, 7 total
  Time:    1m6.529s
Failed:    homeschoolio#build

 ERROR  run failed: command  exited (1)
 ELIFECYCLE  Command failed with exit code 1.