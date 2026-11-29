import { test, expect } from '@playwright/test'

test('shows the todos returned by the API', async ({ page }) => {
  await page.route('**/api/todos', (route) =>
    route.fulfill({ json: [{ id: '1', title: 'Mocked todo' }] }),
  )

  await page.goto('/')

  await expect(page.locator('h1')).toHaveText('ToDo UI')
  await expect(page.getByRole('cell', { name: 'Mocked todo' })).toBeVisible()
})
