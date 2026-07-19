using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DKPL_Sports.Migrations
{
    /// <inheritdoc />
    public partial class AddJwtChatReviewNotificationPayment : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "brands",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__brands__3213E83F7881B3AF", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "categories",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__categori__3213E83F00656091", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "chat_messages",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    senderId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    receiverId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    content = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                    createdAt = table.Column<DateTime>(type: "datetime", nullable: true, defaultValueSql: "(getdate())"),
                    isRead = table.Column<bool>(type: "bit", nullable: false, defaultValue: false),
                    readAt = table.Column<DateTime>(type: "datetime", nullable: true),
                    conversationId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    messageType = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true, defaultValue: "text")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__chat_mes__3213E83F1BAF93AA", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "colors",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__colors__3213E83F74EBA28B", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "events",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    startDate = table.Column<DateTime>(type: "datetime", nullable: true),
                    endDate = table.Column<DateTime>(type: "datetime", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__events__3213E83FC7F0BEC6", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "materials",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__material__3213E83F4512697A", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "membership_levels",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    minPoints = table.Column<int>(type: "int", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__membersh__3213E83F642D5981", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "neck_styles",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__neck_sty__3213E83FFA7325B0", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "roles",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__roles__3213E83F08AF2643", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "sleeve_styles",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__sleeve_s__3213E83F6A8D7A8E", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "sports",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__sports__3213E83F6415D000", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "users",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    fullName = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    email = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    password = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    passwordHash = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                    phone = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true),
                    avatar = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                    gender = table.Column<string>(type: "nvarchar(10)", maxLength: 10, nullable: true),
                    dob = table.Column<DateOnly>(type: "date", nullable: true),
                    isActive = table.Column<bool>(type: "bit", nullable: true, defaultValue: true),
                    rewardPoints = table.Column<int>(type: "int", nullable: true, defaultValue: 0),
                    membershipTier = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    createdAt = table.Column<DateTime>(type: "datetime", nullable: true, defaultValueSql: "(getdate())")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__users__3213E83F87CB0DA6", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "vouchers",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    code = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    discount = table.Column<double>(type: "float", nullable: true),
                    minOrder = table.Column<double>(type: "float", nullable: true),
                    maxDiscount = table.Column<double>(type: "float", nullable: true),
                    usageLimit = table.Column<int>(type: "int", nullable: true),
                    usedCount = table.Column<int>(type: "int", nullable: true, defaultValue: 0),
                    isActive = table.Column<bool>(type: "bit", nullable: true, defaultValue: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__vouchers__3213E83F24B61063", x => x.id);
                });

            migrationBuilder.CreateTable(
                name: "staff",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    fullName = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    email = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    password = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    passwordHash = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                    phone = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true),
                    address = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                    cccd = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    roleId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    createdAt = table.Column<DateTime>(type: "datetime", nullable: true, defaultValueSql: "(getdate())")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__staff__3213E83FA4D6B199", x => x.id);
                    table.ForeignKey(
                        name: "FK__staff__roleId__44FF419A",
                        column: x => x.roleId,
                        principalTable: "roles",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "products",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    name = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    description = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                    categoryId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    brandId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    sportId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    isActive = table.Column<bool>(type: "bit", nullable: true, defaultValue: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__products__3213E83F00C4AE72", x => x.id);
                    table.ForeignKey(
                        name: "FK__products__brandI__5AEE82B9",
                        column: x => x.brandId,
                        principalTable: "brands",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__products__catego__4AB81AF0",
                        column: x => x.categoryId,
                        principalTable: "categories",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__products__sportI__5BE2A6F2",
                        column: x => x.sportId,
                        principalTable: "sports",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "addresses",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    userId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    fullName = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    phone = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true),
                    detail = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                    isDefault = table.Column<bool>(type: "bit", nullable: true, defaultValue: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__addresse__3213E83F10886EF8", x => x.id);
                    table.ForeignKey(
                        name: "FK__addresses__userI__3E52440B",
                        column: x => x.userId,
                        principalTable: "users",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "carts",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    userId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__carts__3213E83F692C58F7", x => x.id);
                    table.ForeignKey(
                        name: "FK__carts__userId__5CD6CB2B",
                        column: x => x.userId,
                        principalTable: "users",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "notifications",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    userId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    type = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    title = table.Column<string>(type: "nvarchar(200)", maxLength: 200, nullable: true),
                    body = table.Column<string>(type: "nvarchar(1000)", maxLength: 1000, nullable: true),
                    data = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    isRead = table.Column<bool>(type: "bit", nullable: false, defaultValue: false),
                    createdAt = table.Column<DateTime>(type: "datetime", nullable: true, defaultValueSql: "(getdate())")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_notifications", x => x.id);
                    table.ForeignKey(
                        name: "FK_notifications_users",
                        column: x => x.userId,
                        principalTable: "users",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "refresh_tokens",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    userId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    token = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    expiresAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    createdAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    revokedAt = table.Column<DateTime>(type: "datetime2", nullable: true),
                    replacedByToken = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_refresh_tokens", x => x.id);
                    table.ForeignKey(
                        name: "FK_refresh_tokens_users",
                        column: x => x.userId,
                        principalTable: "users",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "import_requests",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    staffId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    status = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    createdAt = table.Column<DateTime>(type: "datetime", nullable: true, defaultValueSql: "(getdate())")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__import_r__3213E83F52D32951", x => x.id);
                    table.ForeignKey(
                        name: "FK__import_re__staff__5535A963",
                        column: x => x.staffId,
                        principalTable: "staff",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "event_products",
                columns: table => new
                {
                    eventId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    productId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true)
                },
                constraints: table =>
                {
                    table.ForeignKey(
                        name: "FK__event_pro__event__74AE54BC",
                        column: x => x.eventId,
                        principalTable: "events",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__event_pro__produ__75A278F5",
                        column: x => x.productId,
                        principalTable: "products",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "product_images",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    productId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    imageUrl = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__product___3213E83F828FC108", x => x.id);
                    table.ForeignKey(
                        name: "FK__product_i__produ__5EBF139D",
                        column: x => x.productId,
                        principalTable: "products",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "product_materials",
                columns: table => new
                {
                    productId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    materialId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true)
                },
                constraints: table =>
                {
                    table.ForeignKey(
                        name: "FK__product_m__mater__6C190EBB",
                        column: x => x.materialId,
                        principalTable: "materials",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__product_m__produ__6B24EA82",
                        column: x => x.productId,
                        principalTable: "products",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "product_neck_styles",
                columns: table => new
                {
                    productId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    neckStyleId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true)
                },
                constraints: table =>
                {
                    table.ForeignKey(
                        name: "FK__product_n__neckS__6EF57B66",
                        column: x => x.neckStyleId,
                        principalTable: "neck_styles",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__product_n__produ__6E01572D",
                        column: x => x.productId,
                        principalTable: "products",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "product_sleeve_styles",
                columns: table => new
                {
                    productId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    sleeveStyleId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true)
                },
                constraints: table =>
                {
                    table.ForeignKey(
                        name: "FK__product_s__produ__70DDC3D8",
                        column: x => x.productId,
                        principalTable: "products",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__product_s__sleev__71D1E811",
                        column: x => x.sleeveStyleId,
                        principalTable: "sleeve_styles",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "product_specs",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    productId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    specKey = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    specValue = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__product___3213E83F79EC0AF6", x => x.id);
                    table.ForeignKey(
                        name: "FK__product_s__produ__693CA210",
                        column: x => x.productId,
                        principalTable: "products",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "product_variants",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    productId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    size = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true),
                    colorId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    color = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true),
                    price = table.Column<double>(type: "float", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__product___3213E83F9C08C41C", x => x.id);
                    table.ForeignKey(
                        name: "FK__product_v__color__628FA481",
                        column: x => x.colorId,
                        principalTable: "colors",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__product_v__produ__4D94879B",
                        column: x => x.productId,
                        principalTable: "products",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "orders",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    userId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    addressId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    total = table.Column<double>(type: "float", nullable: true),
                    status = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    paymentMethod = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    expectedDelivery = table.Column<DateTime>(type: "datetime", nullable: true),
                    createdAt = table.Column<DateTime>(type: "datetime", nullable: true, defaultValueSql: "(getdate())")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__orders__3213E83F5061792F", x => x.id);
                    table.ForeignKey(
                        name: "FK__orders__addressI__656C112C",
                        column: x => x.addressId,
                        principalTable: "addresses",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__orders__userId__6477ECF3",
                        column: x => x.userId,
                        principalTable: "users",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "cart_items",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    cartId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    variantId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    quantity = table.Column<int>(type: "int", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__cart_ite__3213E83FF090A9C7", x => x.id);
                    table.ForeignKey(
                        name: "FK__cart_item__cartI__5FB337D6",
                        column: x => x.cartId,
                        principalTable: "carts",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__cart_item__varia__60A75C0F",
                        column: x => x.variantId,
                        principalTable: "product_variants",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "import_items",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    importId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    variantId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    quantity = table.Column<int>(type: "int", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__import_i__3213E83FBFFBFCE4", x => x.id);
                    table.ForeignKey(
                        name: "FK__import_it__impor__5812160E",
                        column: x => x.importId,
                        principalTable: "import_requests",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__import_it__varia__59063A47",
                        column: x => x.variantId,
                        principalTable: "product_variants",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "inventory",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    variantId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    quantity = table.Column<int>(type: "int", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__inventor__3213E83F993DE7E5", x => x.id);
                    table.ForeignKey(
                        name: "FK__inventory__varia__5165187F",
                        column: x => x.variantId,
                        principalTable: "product_variants",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "order_items",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    orderId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    variantId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    quantity = table.Column<int>(type: "int", nullable: true),
                    price = table.Column<double>(type: "float", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__order_it__3213E83F0BEFEC6C", x => x.id);
                    table.ForeignKey(
                        name: "FK__order_ite__order__68487DD7",
                        column: x => x.orderId,
                        principalTable: "orders",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__order_ite__varia__693CA210",
                        column: x => x.variantId,
                        principalTable: "product_variants",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "order_voucher",
                columns: table => new
                {
                    orderId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    voucherId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true)
                },
                constraints: table =>
                {
                    table.ForeignKey(
                        name: "FK__order_vou__order__6FE99F9F",
                        column: x => x.orderId,
                        principalTable: "orders",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK__order_vou__vouch__70DDC3D8",
                        column: x => x.voucherId,
                        principalTable: "vouchers",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "payments",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    orderId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    provider = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true),
                    transactionId = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    status = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: true),
                    amount = table.Column<decimal>(type: "decimal(18,2)", nullable: false),
                    rawResponse = table.Column<string>(type: "nvarchar(max)", nullable: true),
                    createdAt = table.Column<DateTime>(type: "datetime", nullable: true, defaultValueSql: "(getdate())"),
                    updatedAt = table.Column<DateTime>(type: "datetime", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_payments", x => x.id);
                    table.ForeignKey(
                        name: "FK_payments_orders",
                        column: x => x.orderId,
                        principalTable: "orders",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "returns",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    orderId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    reason = table.Column<string>(type: "nvarchar(255)", maxLength: 255, nullable: true),
                    status = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    createdAt = table.Column<DateTime>(type: "datetime", nullable: true, defaultValueSql: "(getdate())")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK__returns__3213E83F07F19566", x => x.id);
                    table.ForeignKey(
                        name: "FK__returns__orderId__7B5B524B",
                        column: x => x.orderId,
                        principalTable: "orders",
                        principalColumn: "id");
                });

            migrationBuilder.CreateTable(
                name: "reviews",
                columns: table => new
                {
                    id = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    userId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    productId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    orderId = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    rating = table.Column<int>(type: "int", nullable: false),
                    content = table.Column<string>(type: "nvarchar(1000)", maxLength: 1000, nullable: true),
                    createdAt = table.Column<DateTime>(type: "datetime", nullable: true, defaultValueSql: "(getdate())")
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_reviews", x => x.id);
                    table.ForeignKey(
                        name: "FK_reviews_orders",
                        column: x => x.orderId,
                        principalTable: "orders",
                        principalColumn: "id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_reviews_products",
                        column: x => x.productId,
                        principalTable: "products",
                        principalColumn: "id");
                    table.ForeignKey(
                        name: "FK_reviews_users",
                        column: x => x.userId,
                        principalTable: "users",
                        principalColumn: "id");
                });

            migrationBuilder.CreateIndex(
                name: "IX_addresses_userId",
                table: "addresses",
                column: "userId");

            migrationBuilder.CreateIndex(
                name: "IX_cart_items_cartId",
                table: "cart_items",
                column: "cartId");

            migrationBuilder.CreateIndex(
                name: "IX_cart_items_variantId",
                table: "cart_items",
                column: "variantId");

            migrationBuilder.CreateIndex(
                name: "UQ__carts__CB9A1CFEB631481B",
                table: "carts",
                column: "userId",
                unique: true,
                filter: "[userId] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_chat_messages_receiverId_isRead",
                table: "chat_messages",
                columns: new[] { "receiverId", "isRead" });

            migrationBuilder.CreateIndex(
                name: "IX_event_products_eventId",
                table: "event_products",
                column: "eventId");

            migrationBuilder.CreateIndex(
                name: "IX_event_products_productId",
                table: "event_products",
                column: "productId");

            migrationBuilder.CreateIndex(
                name: "IX_import_items_importId",
                table: "import_items",
                column: "importId");

            migrationBuilder.CreateIndex(
                name: "IX_import_items_variantId",
                table: "import_items",
                column: "variantId");

            migrationBuilder.CreateIndex(
                name: "IX_import_requests_staffId",
                table: "import_requests",
                column: "staffId");

            migrationBuilder.CreateIndex(
                name: "UQ__inventor__69E44B2C1D0DBA03",
                table: "inventory",
                column: "variantId",
                unique: true,
                filter: "[variantId] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_notifications_userId_isRead",
                table: "notifications",
                columns: new[] { "userId", "isRead" });

            migrationBuilder.CreateIndex(
                name: "IX_order_items_orderId",
                table: "order_items",
                column: "orderId");

            migrationBuilder.CreateIndex(
                name: "IX_order_items_variantId",
                table: "order_items",
                column: "variantId");

            migrationBuilder.CreateIndex(
                name: "IX_order_voucher_voucherId",
                table: "order_voucher",
                column: "voucherId");

            migrationBuilder.CreateIndex(
                name: "UQ__order_vo__0809335CB26C696A",
                table: "order_voucher",
                column: "orderId",
                unique: true,
                filter: "[orderId] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_orders_addressId",
                table: "orders",
                column: "addressId");

            migrationBuilder.CreateIndex(
                name: "IX_orders_userId_status_createdAt",
                table: "orders",
                columns: new[] { "userId", "status", "createdAt" });

            migrationBuilder.CreateIndex(
                name: "IX_payments_orderId",
                table: "payments",
                column: "orderId");

            migrationBuilder.CreateIndex(
                name: "IX_product_images_productId",
                table: "product_images",
                column: "productId");

            migrationBuilder.CreateIndex(
                name: "IX_product_materials_materialId",
                table: "product_materials",
                column: "materialId");

            migrationBuilder.CreateIndex(
                name: "IX_product_materials_productId",
                table: "product_materials",
                column: "productId");

            migrationBuilder.CreateIndex(
                name: "IX_product_neck_styles_neckStyleId",
                table: "product_neck_styles",
                column: "neckStyleId");

            migrationBuilder.CreateIndex(
                name: "IX_product_neck_styles_productId",
                table: "product_neck_styles",
                column: "productId");

            migrationBuilder.CreateIndex(
                name: "IX_product_sleeve_styles_productId",
                table: "product_sleeve_styles",
                column: "productId");

            migrationBuilder.CreateIndex(
                name: "IX_product_sleeve_styles_sleeveStyleId",
                table: "product_sleeve_styles",
                column: "sleeveStyleId");

            migrationBuilder.CreateIndex(
                name: "IX_product_specs_productId",
                table: "product_specs",
                column: "productId");

            migrationBuilder.CreateIndex(
                name: "IX_product_variants_colorId",
                table: "product_variants",
                column: "colorId");

            migrationBuilder.CreateIndex(
                name: "IX_product_variants_productId",
                table: "product_variants",
                column: "productId");

            migrationBuilder.CreateIndex(
                name: "IX_products_brandId",
                table: "products",
                column: "brandId");

            migrationBuilder.CreateIndex(
                name: "IX_products_category_brand_active",
                table: "products",
                columns: new[] { "categoryId", "brandId", "isActive" });

            migrationBuilder.CreateIndex(
                name: "IX_products_sportId",
                table: "products",
                column: "sportId");

            migrationBuilder.CreateIndex(
                name: "IX_refresh_tokens_token",
                table: "refresh_tokens",
                column: "token",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_refresh_tokens_userId",
                table: "refresh_tokens",
                column: "userId");

            migrationBuilder.CreateIndex(
                name: "IX_returns_orderId",
                table: "returns",
                column: "orderId");

            migrationBuilder.CreateIndex(
                name: "IX_reviews_orderId",
                table: "reviews",
                column: "orderId");

            migrationBuilder.CreateIndex(
                name: "IX_reviews_productId",
                table: "reviews",
                column: "productId");

            migrationBuilder.CreateIndex(
                name: "IX_reviews_userId",
                table: "reviews",
                column: "userId");

            migrationBuilder.CreateIndex(
                name: "IX_staff_roleId",
                table: "staff",
                column: "roleId");

            migrationBuilder.CreateIndex(
                name: "UQ__staff__AB6E616429DBAD29",
                table: "staff",
                column: "email",
                unique: true,
                filter: "[email] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "UQ__users__AB6E61649BF4F655",
                table: "users",
                column: "email",
                unique: true,
                filter: "[email] IS NOT NULL");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "cart_items");

            migrationBuilder.DropTable(
                name: "chat_messages");

            migrationBuilder.DropTable(
                name: "event_products");

            migrationBuilder.DropTable(
                name: "import_items");

            migrationBuilder.DropTable(
                name: "inventory");

            migrationBuilder.DropTable(
                name: "membership_levels");

            migrationBuilder.DropTable(
                name: "notifications");

            migrationBuilder.DropTable(
                name: "order_items");

            migrationBuilder.DropTable(
                name: "order_voucher");

            migrationBuilder.DropTable(
                name: "payments");

            migrationBuilder.DropTable(
                name: "product_images");

            migrationBuilder.DropTable(
                name: "product_materials");

            migrationBuilder.DropTable(
                name: "product_neck_styles");

            migrationBuilder.DropTable(
                name: "product_sleeve_styles");

            migrationBuilder.DropTable(
                name: "product_specs");

            migrationBuilder.DropTable(
                name: "refresh_tokens");

            migrationBuilder.DropTable(
                name: "returns");

            migrationBuilder.DropTable(
                name: "reviews");

            migrationBuilder.DropTable(
                name: "carts");

            migrationBuilder.DropTable(
                name: "events");

            migrationBuilder.DropTable(
                name: "import_requests");

            migrationBuilder.DropTable(
                name: "product_variants");

            migrationBuilder.DropTable(
                name: "vouchers");

            migrationBuilder.DropTable(
                name: "materials");

            migrationBuilder.DropTable(
                name: "neck_styles");

            migrationBuilder.DropTable(
                name: "sleeve_styles");

            migrationBuilder.DropTable(
                name: "orders");

            migrationBuilder.DropTable(
                name: "staff");

            migrationBuilder.DropTable(
                name: "colors");

            migrationBuilder.DropTable(
                name: "products");

            migrationBuilder.DropTable(
                name: "addresses");

            migrationBuilder.DropTable(
                name: "roles");

            migrationBuilder.DropTable(
                name: "brands");

            migrationBuilder.DropTable(
                name: "categories");

            migrationBuilder.DropTable(
                name: "sports");

            migrationBuilder.DropTable(
                name: "users");
        }
    }
}
