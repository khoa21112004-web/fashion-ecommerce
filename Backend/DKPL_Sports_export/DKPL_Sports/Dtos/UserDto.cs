using DKPL_Sports.Models;

namespace DKPL_Sports.Dtos;

public class UserDto
{
    public string Id { get; set; } = null!;
    public string? FullName { get; set; }
    public string? Email { get; set; }
    public string? Phone { get; set; }
    public string? Avatar { get; set; }
    public string? Gender { get; set; }
    public DateOnly? Dob { get; set; }
    public bool? IsActive { get; set; }
    public int? RewardPoints { get; set; }
    public string? MembershipTier { get; set; }
    public DateTime? CreatedAt { get; set; }

    public UserDto() { }

    public UserDto(User user)
    {
        Id = user.Id;
        FullName = user.FullName;
        Email = user.Email;
        Phone = user.Phone;
        Avatar = user.Avatar;
        Gender = user.Gender;
        Dob = user.Dob;
        IsActive = user.IsActive;
        RewardPoints = user.RewardPoints;
        MembershipTier = user.MembershipTier;
        CreatedAt = user.CreatedAt;
    }
}

public class StaffDto
{
    public string Id { get; set; } = null!;
    public string? FullName { get; set; }
    public string? Email { get; set; }
    public string? Phone { get; set; }
    public string? Address { get; set; }
    public string? RoleId { get; set; }
    public string? RoleName { get; set; }

    public StaffDto() { }

    public StaffDto(Staff staff)
    {
        Id = staff.Id;
        FullName = staff.FullName;
        Email = staff.Email;
        Phone = staff.Phone;
        Address = staff.Address;
        RoleId = staff.RoleId;
        RoleName = staff.Role?.Name;
    }
}
