I need to build a modern Point of Sale (POS) system for a UAE-based restaurant using Flutter 
with integrations to online food delivery platforms and external order systems.

### BUSINESS CONTEXT
- Target Market: UAE restaurants (small to medium sized)
- Primary Use: Food ordering, payments, inventory, multi-channel orders
- Platforms: Android (primary), iOS (secondary)
- Offline Mode: Must work without internet (local database sync when online)
- Currency: AED (UAE Dirham)
- Language: English + Arabic support

### CORE FEATURES

1. **Authentication & User Management**
   - PIN-based login (4-6 digits)
   - Role-based access (Admin, Manager, Cashier, Waiter, Kitchen)
   - Employee shift tracking
   - Activity logging

2. **Point of Sale (In-House)**
   - Category-based menu (appetizers, mains, beverages, desserts)
   - Item management (name, price, image, modifiers)
   - Table management (dine-in, takeaway, delivery)
   - Order creation with modifiers
   - Order status tracking (pending, confirmed, ready, served, paid)
   - Split bills functionality
   - Discount management

3. **Multi-Channel Order Management**
   - In-house orders (POS terminal)
   - Online platform orders (Talabat, Zomato, Uber Eats, Deliveroo, Noon Food)
   - Website/App orders
   - Phone orders (manual entry)
   - Unified order queue showing all channels
   - Channel-specific order tags/labels

4. **Payment Processing**
   - Cash payment (in-house only)
   - Card payment (Visa, Mastercard)
   - Digital wallets (Apple Pay, Google Pay)
   - Online platform payments (pre-paid on Talabat/Zomato)
   - VAT calculation (5% default)
   - Receipt printing
   - Refunds and adjustments

5. **Kitchen Display System (KDS)**
   - Real-time order display from ALL channels
   - Order preparation tracking
   - Print kitchen tickets (with channel info)
   - Order ready notifications
   - Estimated preparation time display

6. **Inventory Management**
   - Stock level tracking
   - Low stock alerts
   - Ingredient usage per item
   - Sync availability with online platforms (mark items unavailable)
   - Waste/damage logging

7. **Reporting & Analytics**
   - Daily sales summary (by channel)
   - Revenue by category/platform
   - Top selling items
   - Staff performance
   - Peak hours analysis
   - Channel comparison (in-house vs online)

8. **Settings & Configuration**
   - Restaurant info, logo, contact
   - Tax/VAT settings
   - Printer configuration
   - Currency (AED)
   - Language (English/Arabic)

### EXTERNAL INTEGRATIONS

1. **Food Delivery Platforms**
   - **Talabat API**: Real-time order sync, order status updates, cancellations
   - **Zomato API**: Order ingestion, delivery tracking
   - **Uber Eats API**: Order sync, delivery management
   - **Deliveroo API**: Order integration
   - **Noon Food API**: Order management
   
   For each platform:
   - Automatic order push/pull
   - Order status synchronization (pending → confirmed → ready → delivered)
   - Menu sync (availability, prices)
   - Order cancellation handling
   - Delivery time tracking

2. **Custom API Integration**
   - Webhook receiver for custom order sources
   - Standard JSON order format for third-party systems
   - Order status callback to external systems
   - Custom payload mapping

3. **Payment Gateways**
   - Telr
   - PayFort
   - Support for platform-specific payments (Talabat handles own)

### UAE-SPECIFIC REQUIREMENTS
- VAT (5%) compliance
- AED currency support
- Arabic UI + receipt text
- Local payment methods
- Delivery tracking for UAE locations

### DATABASE
- Local: SQLite with Drift ORM
- Cloud backup: Optional Supabase for multi-branch sync
- Real-time order sync with platforms

### ORDER FLOW
External Platform (Talabat/Zomato)

↓

API Webhook Receiver

↓

Parse & Create Order in SQLite

↓

KDS Display (Unified Queue)

↓

Kitchen Prepares

↓

Mark Ready in POS

↓

Update Status to Platform via API

↓

Delivery/Pickup

### UI/UX REQUIREMENTS
- Touch-friendly (large buttons)
- Tablet-optimized
- Dark mode option
- Channel indicators (color-coded: Talabat=Blue, Zomato=Red, In-house=Green, etc.)
- Quick filter by channel
- Minimalist design
- Unified order queue view

### TECH STACK
- Framework: Flutter
- State Management: Riverpod or Provider
- Database: SQLite + Drift ORM
- APIs: REST/GraphQL for platform integrations
- Webhooks: Incoming & outgoing
- UI: Material 3
- Authentication: Custom PIN-based

### API INTEGRATION ARCHITECTURE
Platform APIs Layer:

├── TalabatAPIService

├── ZomatoAPIService

├── UberEatsAPIService

├── DeliverooAPIService

├── NoonFoodAPIService

└── CustomAPIService
Webhook Handler:

├── Receive incoming orders from platforms

├── Parse & normalize order data

├── Create database records

├── Trigger KDS display
Order Sync Manager:

├── Poll platform APIs (every 30 seconds)

├── Update order statuses

├── Handle cancellations

├── Sync menu availability

### SECURITY
- API key encryption
- HTTPS for all external calls
- PIN encryption
- Local data encryption
- Rate limiting on API calls
- Audit logging for all orders

### MVP SCOPE (Phase 1)
1. In-house POS orders
2. Talabat API integration (most popular in UAE)
3. Payment (cash + card)
4. Basic inventory
5. KDS with channel tags
6. Daily sales report
7. Order status sync back to Talabat

### PHASE 2
1. Additional platforms (Zomato, Uber Eats)
2. Menu sync to platforms
3. Advanced inventory (platform-specific availability)
4. Multi-location support
5. Advanced reporting

### DELIVERABLES
1. Functional Flutter app (APK)
2. SQLite schema
3. API integration modules
4. Webhook handler
5. Complete documentation
6. API credentials setup guide

Please provide:
1. Project structure with API layer
2. Core data models (Order, OrderItem, Platform, Payment, etc.)
3. API service classes for each platform
4. Webhook receiver implementation
5. State management setup
6. KDS screen design
7. Database schema with channel tracking
8. Implementation roadmap