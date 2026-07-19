using System;
using System.Collections.Generic;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Models;

public partial class DbDkplSportContext : DbContext
{
    public DbDkplSportContext()
    {
    }

    public DbDkplSportContext(DbContextOptions<DbDkplSportContext> options)
        : base(options)
    {
    }

    public virtual DbSet<Address> Addresses { get; set; }

    public virtual DbSet<Brand> Brands { get; set; }

    public virtual DbSet<Cart> Carts { get; set; }

    public virtual DbSet<CartItem> CartItems { get; set; }

    public virtual DbSet<Category> Categories { get; set; }

    public virtual DbSet<ChatMessage> ChatMessages { get; set; }

    public virtual DbSet<Color> Colors { get; set; }

    public virtual DbSet<Event> Events { get; set; }

    public virtual DbSet<EventProduct> EventProducts { get; set; }

    public virtual DbSet<ImportItem> ImportItems { get; set; }

    public virtual DbSet<ImportRequest> ImportRequests { get; set; }

    public virtual DbSet<Inventory> Inventories { get; set; }

    public virtual DbSet<Material> Materials { get; set; }

    public virtual DbSet<MembershipLevel> MembershipLevels { get; set; }

    public virtual DbSet<NeckStyle> NeckStyles { get; set; }

    public virtual DbSet<Order> Orders { get; set; }

    public virtual DbSet<OrderItem> OrderItems { get; set; }

    public virtual DbSet<OrderVoucher> OrderVouchers { get; set; }

    public virtual DbSet<Product> Products { get; set; }

    public virtual DbSet<ProductImage> ProductImages { get; set; }

    public virtual DbSet<ProductMaterial> ProductMaterials { get; set; }

    public virtual DbSet<ProductNeckStyle> ProductNeckStyles { get; set; }

    public virtual DbSet<ProductSleeveStyle> ProductSleeveStyles { get; set; }

    public virtual DbSet<ProductSpec> ProductSpecs { get; set; }

    public virtual DbSet<ProductVariant> ProductVariants { get; set; }

    public virtual DbSet<Return> Returns { get; set; }

    public virtual DbSet<Role> Roles { get; set; }

    public virtual DbSet<SleeveStyle> SleeveStyles { get; set; }

    public virtual DbSet<Sport> Sports { get; set; }

    public virtual DbSet<Staff> Staff { get; set; }

    public virtual DbSet<User> Users { get; set; }

    public virtual DbSet<Voucher> Vouchers { get; set; }

    public virtual DbSet<RefreshToken> RefreshTokens { get; set; }

    public virtual DbSet<Review> Reviews { get; set; }

    public virtual DbSet<Notification> Notifications { get; set; }

    public virtual DbSet<Payment> Payments { get; set; }

    protected override void OnConfiguring(DbContextOptionsBuilder optionsBuilder)
    {
        if (!optionsBuilder.IsConfigured)
            optionsBuilder.UseSqlServer("Data Source=DELLBTIEN\\SQLDUYLINH;Initial Catalog=DB_dkplSport;Integrated Security=True;Trust Server Certificate=True");
    }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Address>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__addresse__3213E83F10886EF8");

            entity.ToTable("addresses");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Detail)
                .HasMaxLength(255)
                .HasColumnName("detail");
            entity.Property(e => e.FullName)
                .HasMaxLength(100)
                .HasColumnName("fullName");
            entity.Property(e => e.IsDefault)
                .HasDefaultValue(false)
                .HasColumnName("isDefault");
            entity.Property(e => e.Phone)
                .HasMaxLength(20)
                .HasColumnName("phone");
            entity.Property(e => e.UserId)
                .HasMaxLength(50)
                .HasColumnName("userId");

            entity.HasOne(d => d.User).WithMany(p => p.Addresses)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("FK__addresses__userI__3E52440B");
        });

        modelBuilder.Entity<Brand>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__brands__3213E83F7881B3AF");

            entity.ToTable("brands");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Name)
                .HasMaxLength(100)
                .HasColumnName("name");
        });

        modelBuilder.Entity<Cart>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__carts__3213E83F692C58F7");

            entity.ToTable("carts");

            entity.HasIndex(e => e.UserId, "UQ__carts__CB9A1CFEB631481B").IsUnique();

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.UserId)
                .HasMaxLength(50)
                .HasColumnName("userId");

            entity.HasOne(d => d.User).WithOne(p => p.Cart)
                .HasForeignKey<Cart>(d => d.UserId)
                .HasConstraintName("FK__carts__userId__5CD6CB2B");
        });

        modelBuilder.Entity<CartItem>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__cart_ite__3213E83FF090A9C7");

            entity.ToTable("cart_items");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.CartId)
                .HasMaxLength(50)
                .HasColumnName("cartId");
            entity.Property(e => e.Quantity).HasColumnName("quantity");
            entity.Property(e => e.VariantId)
                .HasMaxLength(50)
                .HasColumnName("variantId");

            entity.HasOne(d => d.Cart).WithMany(p => p.CartItems)
                .HasForeignKey(d => d.CartId)
                .HasConstraintName("FK__cart_item__cartI__5FB337D6");

            entity.HasOne(d => d.Variant).WithMany(p => p.CartItems)
                .HasForeignKey(d => d.VariantId)
                .HasConstraintName("FK__cart_item__varia__60A75C0F");
        });

        modelBuilder.Entity<Category>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__categori__3213E83F00656091");

            entity.ToTable("categories");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Name)
                .HasMaxLength(100)
                .HasColumnName("name");
        });

        modelBuilder.Entity<ChatMessage>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__chat_mes__3213E83F1BAF93AA");

            entity.ToTable("chat_messages");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Content)
                .HasMaxLength(255)
                .HasColumnName("content");
            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("createdAt");
            entity.Property(e => e.ReceiverId)
                .HasMaxLength(50)
                .HasColumnName("receiverId");
            entity.Property(e => e.SenderId)
                .HasMaxLength(50)
                .HasColumnName("senderId");
        });

        modelBuilder.Entity<Color>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__colors__3213E83F74EBA28B");

            entity.ToTable("colors");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Name)
                .HasMaxLength(50)
                .HasColumnName("name");
        });

        modelBuilder.Entity<Event>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__events__3213E83FC7F0BEC6");

            entity.ToTable("events");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.EndDate)
                .HasColumnType("datetime")
                .HasColumnName("endDate");
            entity.Property(e => e.DiscountPercent)
                .HasColumnName("discountPercent");
            entity.Property(e => e.Name)
                .HasMaxLength(100)
                .HasColumnName("name");
            entity.Property(e => e.StartDate)
                .HasColumnType("datetime")
                .HasColumnName("startDate");
        });

        modelBuilder.Entity<EventProduct>(entity =>
        {
            entity.HasKey(e => new { e.EventId, e.ProductId });

            entity.ToTable("event_products");

            entity.Property(e => e.EventId)
                .HasMaxLength(50)
                .HasColumnName("eventId");
            entity.Property(e => e.ProductId)
                .HasMaxLength(50)
                .HasColumnName("productId");

            entity.HasOne(d => d.Event).WithMany(p => p.EventProducts)
                .HasForeignKey(d => d.EventId)
                .HasConstraintName("FK__event_pro__event__74AE54BC");

            entity.HasOne(d => d.Product).WithMany()
                .HasForeignKey(d => d.ProductId)
                .HasConstraintName("FK__event_pro__produ__75A278F5");
        });

        modelBuilder.Entity<ImportItem>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__import_i__3213E83FBFFBFCE4");

            entity.ToTable("import_items");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.ImportId)
                .HasMaxLength(50)
                .HasColumnName("importId");
            entity.Property(e => e.Quantity).HasColumnName("quantity");
            entity.Property(e => e.VariantId)
                .HasMaxLength(50)
                .HasColumnName("variantId");

            entity.HasOne(d => d.Import).WithMany(p => p.ImportItems)
                .HasForeignKey(d => d.ImportId)
                .HasConstraintName("FK__import_it__impor__5812160E");

            entity.HasOne(d => d.Variant).WithMany(p => p.ImportItems)
                .HasForeignKey(d => d.VariantId)
                .HasConstraintName("FK__import_it__varia__59063A47");
        });

        modelBuilder.Entity<ImportRequest>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__import_r__3213E83F52D32951");

            entity.ToTable("import_requests");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("createdAt");
            entity.Property(e => e.StaffId)
                .HasMaxLength(50)
                .HasColumnName("staffId");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .HasColumnName("status");

            entity.HasOne(d => d.Staff).WithMany(p => p.ImportRequests)
                .HasForeignKey(d => d.StaffId)
                .HasConstraintName("FK__import_re__staff__5535A963");
        });

        modelBuilder.Entity<Inventory>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__inventor__3213E83F993DE7E5");

            entity.ToTable("inventory");

            entity.HasIndex(e => e.VariantId, "UQ__inventor__69E44B2C1D0DBA03").IsUnique();

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Quantity).HasColumnName("quantity");
            entity.Property(e => e.VariantId)
                .HasMaxLength(50)
                .HasColumnName("variantId");

            entity.HasOne(d => d.Variant).WithOne(p => p.Inventory)
                .HasForeignKey<Inventory>(d => d.VariantId)
                .HasConstraintName("FK__inventory__varia__5165187F");
        });

        modelBuilder.Entity<Material>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__material__3213E83F4512697A");

            entity.ToTable("materials");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Name)
                .HasMaxLength(100)
                .HasColumnName("name");
        });

        modelBuilder.Entity<MembershipLevel>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__membersh__3213E83F642D5981");

            entity.ToTable("membership_levels");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.MinPoints).HasColumnName("minPoints");
            entity.Property(e => e.Name)
                .HasMaxLength(50)
                .HasColumnName("name");
        });

        modelBuilder.Entity<NeckStyle>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__neck_sty__3213E83FFA7325B0");

            entity.ToTable("neck_styles");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Name)
                .HasMaxLength(50)
                .HasColumnName("name");
        });

        modelBuilder.Entity<Order>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__orders__3213E83F5061792F");

            entity.ToTable("orders");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.AddressId)
                .HasMaxLength(50)
                .HasColumnName("addressId");
            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("createdAt");
            entity.Property(e => e.ExpectedDelivery)
                .HasColumnType("datetime")
                .HasColumnName("expectedDelivery");
            entity.Property(e => e.PaymentMethod)
                .HasMaxLength(50)
                .HasColumnName("paymentMethod");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .HasColumnName("status");
            entity.Property(e => e.Total).HasColumnName("total");
            entity.Property(e => e.UserId)
                .HasMaxLength(50)
                .HasColumnName("userId");

            entity.HasOne(d => d.Address).WithMany(p => p.Orders)
                .HasForeignKey(d => d.AddressId)
                .HasConstraintName("FK__orders__addressI__656C112C");

            entity.HasOne(d => d.User).WithMany(p => p.Orders)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("FK__orders__userId__6477ECF3");
        });

        modelBuilder.Entity<OrderItem>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__order_it__3213E83F0BEFEC6C");

            entity.ToTable("order_items");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.OrderId)
                .HasMaxLength(50)
                .HasColumnName("orderId");
            entity.Property(e => e.Price).HasColumnName("price");
            entity.Property(e => e.Quantity).HasColumnName("quantity");
            entity.Property(e => e.VariantId)
                .HasMaxLength(50)
                .HasColumnName("variantId");

            entity.HasOne(d => d.Order).WithMany(p => p.OrderItems)
                .HasForeignKey(d => d.OrderId)
                .HasConstraintName("FK__order_ite__order__68487DD7");

            entity.HasOne(d => d.Variant).WithMany(p => p.OrderItems)
                .HasForeignKey(d => d.VariantId)
                .HasConstraintName("FK__order_ite__varia__693CA210");
        });

        modelBuilder.Entity<OrderVoucher>(entity =>
        {
            entity.HasKey(e => e.OrderId).HasName("PK_order_voucher");
            entity.ToTable("order_voucher");

            entity.HasIndex(e => e.OrderId, "UQ__order_vo__0809335CB26C696A").IsUnique();

            entity.Property(e => e.OrderId)
                .HasMaxLength(50)
                .HasColumnName("orderId");
            entity.Property(e => e.VoucherId)
                .HasMaxLength(50)
                .HasColumnName("voucherId");

            entity.HasOne(d => d.Order).WithOne()
                .HasForeignKey<OrderVoucher>(d => d.OrderId)
                .HasConstraintName("FK__order_vou__order__6FE99F9F");

            entity.HasOne(d => d.Voucher).WithMany()
                .HasForeignKey(d => d.VoucherId)
                .HasConstraintName("FK__order_vou__vouch__70DDC3D8");
        });

        modelBuilder.Entity<Product>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__products__3213E83F00C4AE72");

            entity.ToTable("products");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.BrandId)
                .HasMaxLength(50)
                .HasColumnName("brandId");
            entity.Property(e => e.CategoryId)
                .HasMaxLength(50)
                .HasColumnName("categoryId");
            entity.Property(e => e.Description)
                .HasMaxLength(255)
                .HasColumnName("description");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true)
                .HasColumnName("isActive");
            entity.Property(e => e.Name)
                .HasMaxLength(100)
                .HasColumnName("name");
            entity.Property(e => e.SportId)
                .HasMaxLength(50)
                .HasColumnName("sportId");

            entity.HasOne(d => d.Brand).WithMany(p => p.Products)
                .HasForeignKey(d => d.BrandId)
                .HasConstraintName("FK__products__brandI__5AEE82B9");

            entity.HasOne(d => d.Category).WithMany(p => p.Products)
                .HasForeignKey(d => d.CategoryId)
                .HasConstraintName("FK__products__catego__4AB81AF0");

            entity.HasOne(d => d.Sport).WithMany(p => p.Products)
                .HasForeignKey(d => d.SportId)
                .HasConstraintName("FK__products__sportI__5BE2A6F2");
        });

        modelBuilder.Entity<ProductImage>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__product___3213E83F828FC108");

            entity.ToTable("product_images");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.ImageUrl)
                .HasMaxLength(255)
                .HasColumnName("imageUrl");
            entity.Property(e => e.ProductId)
                .HasMaxLength(50)
                .HasColumnName("productId");

            entity.HasOne(d => d.Product).WithMany(p => p.ProductImages)
                .HasForeignKey(d => d.ProductId)
                .HasConstraintName("FK__product_i__produ__5EBF139D");
        });

        modelBuilder.Entity<ProductMaterial>(entity =>
        {
            entity.ToTable("product_materials");

            entity.HasKey(e => new { e.ProductId, e.MaterialId });

            entity.Property(e => e.MaterialId)
                .HasMaxLength(50)
                .HasColumnName("materialId");
            entity.Property(e => e.ProductId)
                .HasMaxLength(50)
                .HasColumnName("productId");

            entity.HasOne(d => d.Material).WithMany()
                .HasForeignKey(d => d.MaterialId)
                .HasConstraintName("FK__product_m__mater__6C190EBB");

            entity.HasOne(d => d.Product).WithMany()
                .HasForeignKey(d => d.ProductId)
                .HasConstraintName("FK__product_m__produ__6B24EA82");
        });

        modelBuilder.Entity<ProductNeckStyle>(entity =>
        {
            entity.ToTable("product_neck_styles");

            entity.HasKey(e => new { e.ProductId, e.NeckStyleId });

            entity.Property(e => e.NeckStyleId)
                .HasMaxLength(50)
                .HasColumnName("neckStyleId");
            entity.Property(e => e.ProductId)
                .HasMaxLength(50)
                .HasColumnName("productId");

            entity.HasOne(d => d.NeckStyle).WithMany()
                .HasForeignKey(d => d.NeckStyleId)
                .HasConstraintName("FK__product_n__neckS__6EF57B66");

            entity.HasOne(d => d.Product).WithMany()
                .HasForeignKey(d => d.ProductId)
                .HasConstraintName("FK__product_n__produ__6E01572D");
        });

        modelBuilder.Entity<ProductSleeveStyle>(entity =>
        {
            entity.ToTable("product_sleeve_styles");

            entity.HasKey(e => new { e.ProductId, e.SleeveStyleId });

            entity.Property(e => e.ProductId)
                .HasMaxLength(50)
                .HasColumnName("productId");
            entity.Property(e => e.SleeveStyleId)
                .HasMaxLength(50)
                .HasColumnName("sleeveStyleId");

            entity.HasOne(d => d.Product).WithMany()
                .HasForeignKey(d => d.ProductId)
                .HasConstraintName("FK__product_s__produ__70DDC3D8");

            entity.HasOne(d => d.SleeveStyle).WithMany()
                .HasForeignKey(d => d.SleeveStyleId)
                .HasConstraintName("FK__product_s__sleev__71D1E811");
        });

        modelBuilder.Entity<ProductSpec>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__product___3213E83F79EC0AF6");

            entity.ToTable("product_specs");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.ProductId)
                .HasMaxLength(50)
                .HasColumnName("productId");
            entity.Property(e => e.SpecKey)
                .HasMaxLength(100)
                .HasColumnName("specKey");
            entity.Property(e => e.SpecValue)
                .HasMaxLength(255)
                .HasColumnName("specValue");

            entity.HasOne(d => d.Product).WithMany(p => p.ProductSpecs)
                .HasForeignKey(d => d.ProductId)
                .HasConstraintName("FK__product_s__produ__693CA210");
        });

        modelBuilder.Entity<ProductVariant>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__product___3213E83F9C08C41C");

            entity.ToTable("product_variants");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Color)
                .HasMaxLength(20)
                .HasColumnName("color");
            entity.Property(e => e.ColorId)
                .HasMaxLength(50)
                .HasColumnName("colorId");
            entity.Property(e => e.Price).HasColumnName("price");
            entity.Property(e => e.ProductId)
                .HasMaxLength(50)
                .HasColumnName("productId");
            entity.Property(e => e.Size)
                .HasMaxLength(20)
                .HasColumnName("size");

            entity.HasOne(d => d.ColorNavigation).WithMany(p => p.ProductVariants)
                .HasForeignKey(d => d.ColorId)
                .HasConstraintName("FK__product_v__color__628FA481");

            entity.HasOne(d => d.Product).WithMany(p => p.ProductVariants)
                .HasForeignKey(d => d.ProductId)
                .HasConstraintName("FK__product_v__produ__4D94879B");
        });

        modelBuilder.Entity<Return>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__returns__3213E83F07F19566");

            entity.ToTable("returns");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("createdAt");
            entity.Property(e => e.OrderId)
                .HasMaxLength(50)
                .HasColumnName("orderId");
            entity.Property(e => e.Reason)
                .HasMaxLength(255)
                .HasColumnName("reason");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .HasColumnName("status");
            entity.Property(e => e.ReturnType)
                .HasMaxLength(20)
                .HasDefaultValue("return")
                .HasColumnName("returnType");
            entity.Property(e => e.Images)
                .HasColumnType("nvarchar(max)")
                .HasColumnName("images");
            entity.Property(e => e.AdminNote)
                .HasMaxLength(500)
                .HasColumnName("adminNote");
            entity.Property(e => e.UpdatedAt)
                .HasColumnType("datetime")
                .HasColumnName("updatedAt");

            entity.HasOne(d => d.Order).WithMany(p => p.Returns)
                .HasForeignKey(d => d.OrderId)
                .HasConstraintName("FK__returns__orderId__7B5B524B");
        });

        modelBuilder.Entity<Role>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__roles__3213E83F08AF2643");

            entity.ToTable("roles");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Name)
                .HasMaxLength(50)
                .HasColumnName("name");
        });

        modelBuilder.Entity<SleeveStyle>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__sleeve_s__3213E83F6A8D7A8E");

            entity.ToTable("sleeve_styles");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Name)
                .HasMaxLength(50)
                .HasColumnName("name");
        });

        modelBuilder.Entity<Sport>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__sports__3213E83F6415D000");

            entity.ToTable("sports");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Name)
                .HasMaxLength(100)
                .HasColumnName("name");
        });

        modelBuilder.Entity<Staff>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__staff__3213E83FA4D6B199");

            entity.ToTable("staff");

            entity.HasIndex(e => e.Email, "UQ__staff__AB6E616429DBAD29").IsUnique();

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Address)
                .HasMaxLength(255)
                .HasColumnName("address");
            entity.Property(e => e.Cccd)
                .HasMaxLength(50)
                .HasColumnName("cccd");
            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("createdAt");
            entity.Property(e => e.Email)
                .HasMaxLength(100)
                .HasColumnName("email");
            entity.Property(e => e.FullName)
                .HasMaxLength(100)
                .HasColumnName("fullName");
            entity.Property(e => e.Password)
                .HasMaxLength(100)
                .HasColumnName("password");
            entity.Property(e => e.Phone)
                .HasMaxLength(20)
                .HasColumnName("phone");
            entity.Property(e => e.RoleId)
                .HasMaxLength(50)
                .HasColumnName("roleId");

            entity.HasOne(d => d.Role).WithMany(p => p.Staff)
                .HasForeignKey(d => d.RoleId)
                .HasConstraintName("FK__staff__roleId__44FF419A");
        });

        modelBuilder.Entity<User>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__users__3213E83F87CB0DA6");

            entity.ToTable("users", tb => tb.UseSqlOutputClause(false));

            entity.HasIndex(e => e.Email, "UQ__users__AB6E61649BF4F655").IsUnique();

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Avatar)
                .HasMaxLength(255)
                .HasColumnName("avatar");
            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("createdAt");
            entity.Property(e => e.Dob).HasColumnName("dob");
            entity.Property(e => e.Email)
                .HasMaxLength(100)
                .HasColumnName("email");
            entity.Property(e => e.FullName)
                .HasMaxLength(100)
                .HasColumnName("fullName");
            entity.Property(e => e.Gender)
                .HasMaxLength(10)
                .HasColumnName("gender");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true)
                .HasColumnName("isActive");
            entity.Property(e => e.MembershipTier)
                .HasMaxLength(50)
                .HasColumnName("membershipTier");
            entity.Property(e => e.Password)
                .HasMaxLength(100)
                .HasColumnName("password");
            entity.Property(e => e.Phone)
                .HasMaxLength(20)
                .HasColumnName("phone");
            entity.Property(e => e.RewardPoints)
                .HasDefaultValue(0)
                .HasColumnName("rewardPoints");
        });

        modelBuilder.Entity<Voucher>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK__vouchers__3213E83F24B61063");

            entity.ToTable("vouchers");

            entity.Property(e => e.Id)
                .HasMaxLength(50)
                .HasColumnName("id");
            entity.Property(e => e.Code)
                .HasMaxLength(50)
                .HasColumnName("code");
            entity.Property(e => e.Discount).HasColumnName("discount");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true)
                .HasColumnName("isActive");
            entity.Property(e => e.MaxDiscount).HasColumnName("maxDiscount");
            entity.Property(e => e.MinOrder).HasColumnName("minOrder");
            entity.Property(e => e.UsageLimit).HasColumnName("usageLimit");
            entity.Property(e => e.UsedCount)
                .HasDefaultValue(0)
                .HasColumnName("usedCount");
        });

        // Cột mới trong bảng users
        modelBuilder.Entity<User>(entity =>
        {
            entity.Property(e => e.PasswordHash)
                .HasMaxLength(255)
                .HasColumnName("passwordHash");
        });

        // Cột mới trong bảng staff
        modelBuilder.Entity<Staff>(entity =>
        {
            entity.Property(e => e.PasswordHash)
                .HasMaxLength(255)
                .HasColumnName("passwordHash");
        });

        // Cột mới trong chat_messages
        modelBuilder.Entity<ChatMessage>(entity =>
        {
            entity.Property(e => e.IsRead)
                .HasDefaultValue(false)
                .HasColumnName("isRead");
            entity.Property(e => e.ReadAt)
                .HasColumnType("datetime")
                .HasColumnName("readAt");
            entity.Property(e => e.ConversationId)
                .HasMaxLength(50)
                .HasColumnName("conversationId");
            entity.Property(e => e.MessageType)
                .HasMaxLength(20)
                .HasDefaultValue("text")
                .HasColumnName("messageType");
            entity.HasIndex(e => new { e.ReceiverId, e.IsRead })
                .HasDatabaseName("IX_chat_messages_receiverId_isRead");
        });

        modelBuilder.Entity<RefreshToken>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_refresh_tokens");
            entity.ToTable("refresh_tokens");
            entity.Property(e => e.Id).HasMaxLength(50).HasColumnName("id");
            entity.Property(e => e.UserId).HasMaxLength(50).HasColumnName("userId");
            entity.Property(e => e.Token).HasMaxLength(500).HasColumnName("token");
            entity.Property(e => e.ExpiresAt).HasColumnType("datetime2").HasColumnName("expiresAt");
            entity.Property(e => e.CreatedAt).HasColumnType("datetime2").HasColumnName("createdAt");
            entity.Property(e => e.RevokedAt).HasColumnType("datetime2").HasColumnName("revokedAt");
            entity.Property(e => e.ReplacedByToken).HasMaxLength(500).HasColumnName("replacedByToken");
            entity.Ignore(e => e.IsActive);
            entity.HasIndex(e => e.Token).HasDatabaseName("IX_refresh_tokens_token").IsUnique();
            entity.HasOne(e => e.User).WithMany()
                .HasForeignKey(e => e.UserId)
                .OnDelete(DeleteBehavior.Cascade)
                .HasConstraintName("FK_refresh_tokens_users");
        });

        modelBuilder.Entity<Review>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_reviews");
            entity.ToTable("reviews");
            entity.Property(e => e.Id).HasMaxLength(50).HasColumnName("id");
            entity.Property(e => e.UserId).HasMaxLength(50).HasColumnName("userId");
            entity.Property(e => e.ProductId).HasMaxLength(50).HasColumnName("productId");
            entity.Property(e => e.OrderId).HasMaxLength(50).HasColumnName("orderId");
            entity.Property(e => e.Rating).HasColumnName("rating");
            entity.Property(e => e.Content).HasMaxLength(1000).HasColumnName("content");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getdate())").HasColumnType("datetime").HasColumnName("createdAt");
            entity.HasOne(e => e.User).WithMany().HasForeignKey(e => e.UserId).HasConstraintName("FK_reviews_users");
            entity.HasOne(e => e.Product).WithMany().HasForeignKey(e => e.ProductId).HasConstraintName("FK_reviews_products");
            entity.HasOne(e => e.Order).WithMany().HasForeignKey(e => e.OrderId).OnDelete(DeleteBehavior.Restrict).HasConstraintName("FK_reviews_orders");
        });

        modelBuilder.Entity<Notification>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_notifications");
            entity.ToTable("notifications");
            entity.Property(e => e.Id).HasMaxLength(50).HasColumnName("id");
            entity.Property(e => e.UserId).HasMaxLength(50).HasColumnName("userId");
            entity.Property(e => e.Type).HasMaxLength(50).HasColumnName("type");
            entity.Property(e => e.Title).HasMaxLength(200).HasColumnName("title");
            entity.Property(e => e.Body).HasMaxLength(1000).HasColumnName("body");
            entity.Property(e => e.Data).HasColumnType("nvarchar(max)").HasColumnName("data");
            entity.Property(e => e.IsRead).HasDefaultValue(false).HasColumnName("isRead");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getdate())").HasColumnType("datetime").HasColumnName("createdAt");
            entity.HasIndex(e => new { e.UserId, e.IsRead }).HasDatabaseName("IX_notifications_userId_isRead");
            entity.HasOne(e => e.User).WithMany().HasForeignKey(e => e.UserId).HasConstraintName("FK_notifications_users");
        });

        modelBuilder.Entity<Payment>(entity =>
        {
            entity.HasKey(e => e.Id).HasName("PK_payments");
            entity.ToTable("payments");
            entity.Property(e => e.Id).HasMaxLength(50).HasColumnName("id");
            entity.Property(e => e.OrderId).HasMaxLength(50).HasColumnName("orderId");
            entity.Property(e => e.Provider).HasMaxLength(20).HasColumnName("provider");
            entity.Property(e => e.TransactionId).HasMaxLength(100).HasColumnName("transactionId");
            entity.Property(e => e.Status).HasMaxLength(20).HasColumnName("status");
            entity.Property(e => e.Amount).HasColumnType("decimal(18,2)").HasColumnName("amount");
            entity.Property(e => e.RawResponse).HasColumnType("nvarchar(max)").HasColumnName("rawResponse");
            entity.Property(e => e.CreatedAt).HasDefaultValueSql("(getdate())").HasColumnType("datetime").HasColumnName("createdAt");
            entity.Property(e => e.UpdatedAt).HasColumnType("datetime").HasColumnName("updatedAt");
            entity.HasOne(e => e.Order).WithMany().HasForeignKey(e => e.OrderId).OnDelete(DeleteBehavior.Restrict).HasConstraintName("FK_payments_orders");
        });

        // Index bổ sung E4
        modelBuilder.Entity<Product>()
            .HasIndex(e => new { e.CategoryId, e.BrandId, e.IsActive })
            .HasDatabaseName("IX_products_category_brand_active");

        modelBuilder.Entity<Order>()
            .HasIndex(e => new { e.UserId, e.Status, e.CreatedAt })
            .HasDatabaseName("IX_orders_userId_status_createdAt");

        modelBuilder.Entity<CartItem>()
            .HasIndex(e => e.CartId)
            .HasDatabaseName("IX_cart_items_cartId");

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}
