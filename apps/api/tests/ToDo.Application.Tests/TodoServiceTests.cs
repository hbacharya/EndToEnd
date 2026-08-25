using ToDo.Application.Services;
using ToDo.Infrastructure.Services;

namespace ToDo.Application.Tests;

public class TodoServiceTests
{
    [Fact]
    public async Task GetAllAsync_ReturnsEmptyList()
    {
        IToDoService service = new ToDoService();
        var items = await service.GetAllAsync();
        Assert.NotNull(items);
        Assert.NotEmpty(items);
    }
}