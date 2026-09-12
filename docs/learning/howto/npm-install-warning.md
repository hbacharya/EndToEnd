[← Back to learning index](../README.md)

Initial warnings 

`
npm warn EBADENGINE Unsupported engine {
npm warn EBADENGINE   package: 'todo-ui@0.0.0',
npm warn EBADENGINE   required: { node: '^22.18.0 || >=25.00.0' },
npm warn EBADENGINE   current: { node: 'v25.6.1', npm: '11.19.0' }
npm warn EBADENGINE }
npm warn EBADENGINE Unsupported engine {
npm warn EBADENGINE   package: 'npm-run-all2@9.0.3',
npm warn EBADENGINE   required: { npm: '>= 10', node: '^22.22.2 || ^24.15.0 || >=26.0.0' },
npm warn EBADENGINE   current: { node: 'v25.6.1', npm: '11.19.0' }
npm warn EBADENGINE }
npm warn EBADENGINE Unsupported engine {
npm warn EBADENGINE   package: 'read-package-json-fast@6.0.0',
npm warn EBADENGINE   required: { node: '^22.22.2 || ^24.15.0 || >=26.0.0' },
npm warn EBADENGINE   current: { node: 'v25.6.1', npm: '11.19.0' }
npm warn EBADENGINE }
npm warn EBADENGINE Unsupported engine {
npm warn EBADENGINE   package: 'which@7.0.0',
npm warn EBADENGINE   required: { npm: '>= 10', node: '^22.22.2 || ^24.15.0 || >=26.0.0' },
npm warn EBADENGINE   current: { node: 'v25.6.1', npm: '11.19.0' }
npm warn EBADENGINE }
npm warn EBADENGINE Unsupported engine {
npm warn EBADENGINE   package: 'json-parse-even-better-errors@6.0.0',
npm warn EBADENGINE   required: { node: '^22.22.2 || ^24.15.0 || >=26.0.0' },
npm warn EBADENGINE   current: { node: 'v25.6.1', npm: '11.19.0' }
npm warn EBADENGINE }
npm warn EBADENGINE Unsupported engine {
npm warn EBADENGINE   package: 'npm-normalize-package-bin@6.0.0',
npm warn EBADENGINE   required: { node: '^22.22.2 || ^24.15.0 || >=26.0.0' },
npm warn EBADENGINE   current: { node: 'v25.6.1', npm: '11.19.0' }
npm warn EBADENGINE }
npm warn deprecated glob@10.5.0: Old versions of glob are not supported, and contain widely publicized security vulnerabilities, which have been fixed in the current version. Please update. Support for old versions may be purchased (at exorbitant rates) by contacting i@izs.me
`

To fix: Updated node to latest version
- 1. Installed latest version of nvm
- 2. Updated node using
`
nvm install latest 
`
- 3. Set to use the latest version
`
nvm use latest
`
- 4. Restart VS Code
- 5. Removed existing version by running inside VS Code terminal
`
Remove-Item -Recurse -Force node_modules, package-lock.json
` 
- 6. Tried reinstall
`
npm install
`

Got another warning
`
npm warn deprecated glob@10.5.0: Old versions of glob are not supported, and contain widely publicized security vulnerabilities, which have been fixed in the current version. Please update. Support for old versions may be purchased (at exorbitant rates) by contacting i@izs.me
`

To Resolve
1. Find current installed version of glob
`
npm install glob@latest
`
2. Removed packages again
`
Remove-Item -Recurse -Force node_modules, package-lock.json
`
3. Install again
`
Still Error
`
4. Check dependency of glob
`
npm ls glob
todo-ui@0.0.0 C:\Learn\EndToEnd\apps\ui
├─┬ @vue/test-utils@2.4.11
│ └─┬ js-beautify@1.15.4
│   └── glob@10.5.0
└── glob@13.0.6
`
5. Above info says that the old version of glob@10.5.0 is coming via the js-beautify@1.15.4 which comes via the @vue/test-utils@2.4.11.
So try to update them 
`
npm install js-beautify@latest
npm install @vue/test-utils@latest
`
6. Check dependency again
`
PS C:\Hardik\Learn\EndToEnd\apps\ui> npm ls glob              
todo-ui@0.0.0 C:\Learn\EndToEnd\apps\ui
├─┬ @vue/test-utils@2.4.11
│ └─┬ js-beautify@1.15.4
│   └── glob@10.5.0
├── glob@13.0.6
└─┬ js-beautify@2.0.3
  └── glob@13.0.6 deduped
`
7. This means that there are two js-beautify and we can override it by adding following in package.json and remove direct reference from "dependencies"
`
"overrides": {
  "js-beautify": "2.0.3"
}
`