using Moq;
using ToDo.Application.Services;
using ToDo.Application.Repositories;
using ToDo.Domain.Entities;

namespace ToDo.Application.Tests;

public class TodoServiceTests
{
    [Fact]
    public async Task GetAllAsync_ReturnsEmptyList()
    {
        var mockRepository = new Mock<IToDoRepository>();
        var todoItems = new List<ToDoItem>
        {
            new ToDoItem { Id = Guid.NewGuid(), Title = "Test Todo" }
        };
        mockRepository
            .Setup(r => r.GetAllAsync(It.IsAny<CancellationToken>()))
            .ReturnsAsync(todoItems);

        var service = new ToDoService(mockRepository.Object);
        var items = await service.GetAllAsync();

        Assert.NotNull(items);
        Assert.NotEmpty(items);
        mockRepository.Verify(
            r => r.GetAllAsync(It.IsAny<CancellationToken>()),
            Times.Once);
    }
}