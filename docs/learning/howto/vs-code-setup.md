[← Back to learning index](../README.md)

# 1. Install Vue (Official) plugin
# 2. Enable Typescript navigation 
2.1 Install typescript
```powershell
npm install --save-dev typescript
```

2.2 Set Type script 
- Open any .ts file
- Set Use Workspace Version for Type Script
    Command Palette: Press Ctrl+Shift+P, type Select TypeScript Version (you can just type Select TypeScript), then pick Use Workspace Version.
    OR
    Status-bar shortcut: Click the TypeScript version in the bottom-right status bar → Select TypeScript Version... → Use Workspace Version.

# 3. Find typescript compilation error
- Install vite checker
```powershell
npm install -D vite-plugin-checker vue-tsc
```

- Update `vite.config.ts` as below
```typescript
import checker from 'vite-plugin-checker'

export default defineConfig({
  plugins: [
    vue(),
    checker({ typescript: true, vueTsc: true })
    ]
})
```
- Update packge.json's `  "scripts":  ` as below to get the error when running `npm run dev`
```json
    "typecheck": "vue-tsc --noEmit --project tsconfig.app.json",
"dev": "npm run typecheck && vite"
```


# Run on specific port
Add following in packge.json's `  "scripts":  `
```json
  "dev": "npm run typecheck && vite --port 5174",
 ```