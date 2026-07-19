namespace DKPL_Sports.Models
{
    public partial class Event
    {
        public virtual ICollection<EventProduct> EventProducts { get; set; } = new List<EventProduct>();
    }
}