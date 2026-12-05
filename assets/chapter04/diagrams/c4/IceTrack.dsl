workspace "IceTrack Platform" "IoT cold-chain monitoring platform for refrigeration equipment: ESP32 devices, an on-site edge gateway, a cloud platform API, web and mobile applications, and a public landing page." {

    !identifiers hierarchical

    model {
        // DDD component modeling rules:
        // 1. Components are tagged by layer: Interface, Application, DomainAggregate, DomainService, Infrastructure.
        // 2. ACL/adaptation components use the suffix "ACL"; scheduled or orchestration components use "Scheduler", "Worker" or "Service".
        // 3. Inbound requests go through Interface and Application components before reaching the domain layer.
        // 4. The cloud platform is a modular monolith: each bounded context is a module of one Spring Boot deployable,
        //    so each is modeled as a container tagged "Module"; they share one PostgreSQL database and talk through
        //    context facades (synchronous ACL calls) and integration events (Spring event bus with a transactional outbox).

        visitor = person "Visitor" "Anonymous person who learns about IceTrack on the landing page and may sign up." "Visitor"
        owner = person "Business Owner" "Owner of an ice cream parlor, store or restaurant with refrigeration equipment; monitors units, handles alerts and requests service from the web application."
        technician = person "Field Technician" "Refrigeration technician who serves orders from the mobile application and works on the units on site."
        administrator = person "Platform Administrator" "Operates the platform: supervises owners, technicians, units, alerts and orders, suspends accounts and sends notices."

        googleIdentity = softwareSystem "Google Identity Services" "Signs users in with their Google account (OAuth 2.0 / OpenID Connect ID tokens)." "External,Google"
        firebaseMessaging = softwareSystem "Firebase Cloud Messaging" "Delivers push notifications to the technicians' phones." "External,Firebase"
        googleMaps = softwareSystem "Google Maps Platform" "Geocoding, Places autocomplete and maps used to verify site addresses and guide technicians." "External,GoogleMaps"
        googleCloudStorage = softwareSystem "Google Cloud Storage" "Stores the generated report files (PDF, Excel, CSV)." "External,GoogleCloud"
        sensorHardware = softwareSystem "IceTrack Device Hardware" "ESP32 board with DHT11/DHT22 temperature and humidity probe, light sensor, PIR sensor, WS2812 status strip, buzzer, 16x2 I2C LCD and maintenance button." "Hardware,ESP32"

        iceTrack = softwareSystem "IceTrack Platform" "Monitors the temperature of refrigeration equipment, raises alerts, coordinates service requests between owners and technicians, and reports cold-chain indicators." {

            landingPage = container "Landing Page" "Public site with the value proposition per segment and the calls to action to the platform." "HTML, CSS, JavaScript" "StaticContent,HTML"

            webApp = container "Web Application" "Owner and administrator channel, executed in the browser." "TypeScript, Angular 22" "Browser,Angular" {
                webIam = component "IAM Views" "Interface: Sign-in, registration, Google account linking and legal consent; routes each role to its area." "Angular" "Interface,UI"
                webProfiles = component "Profiles Views" "Interface: Owner dashboard, profile settings and the searchable technician directory." "Angular" "Interface,UI"
                webAssets = component "Assets Views" "Interface: Sites with Google Maps address verification, equipment, thresholds and threshold change proposals." "Angular" "Interface,UI"
                webDevice = component "Device Views" "Interface: Device pairing and credentials, and the buzzer switch shown during an excursion." "Angular" "Interface,UI"
                webMonitoring = component "Monitoring Views" "Interface: Live dashboard, equipment telemetry (temperature, humidity, light, door) and the alert lifecycle." "Angular" "Interface,UI"
                webService = component "Service Request Views" "Interface: Create, follow, assign and review service requests." "Angular" "Interface,UI"
                webNotifications = component "Notification Center" "Interface: Inbox with read, archive and acknowledge-alert actions, and the live unread badge." "Angular" "Interface,UI"
                webReporting = component "Reporting Views" "Interface: Request, follow and download cold-chain reports." "Angular" "Interface,UI"
                webAdministration = component "Administration Views" "Interface: Platform summary, accounts (suspend and reactivate), units, alerts, orders and technician notices." "Angular" "Interface,UI"
                webStores = component "Context Stores and Use Cases" "Application: Signal stores and use cases per bounded context, talking to ports bound to API adapters and cross-context facades." "Angular" "Application"
                webApiClient = component "Platform API Adapters" "Infrastructure: HTTP adapters per context with JWT interceptor and error mapping." "Angular HttpClient" "Infrastructure"
                webStreamClient = component "Owner Stream Client" "Infrastructure: Server-sent events client for live readings, alert changes and the unread count." "EventSource" "Infrastructure"
            }

            mobileApp = container "Mobile Application" "Technician and administrator channel on Android." "Dart, Flutter" "MobileApp,Flutter" {
                mobileIam = component "IAM Screens" "Interface: Sign-in with Google or password, registration and legal consent." "Flutter" "Interface,UI"
                mobileOrders = component "Service Request Screens" "Interface: Orders, order detail with site navigation, and intervention recording that works offline." "Flutter" "Interface,UI"
                mobileMonitoring = component "Monitoring Screens" "Interface: Equipment telemetry (temperature, humidity, light) and alerts." "Flutter" "Interface,UI"
                mobileDeviceTools = component "Device Tools Screen" "Interface: Maintenance mode, buzzer mute and signal test given through the cloud, with the state the device reports back." "Flutter" "Interface,UI"
                mobileAssets = component "Threshold Proposal Screens" "Interface: Propose, follow and cancel threshold changes." "Flutter" "Interface,UI"
                mobileProfiles = component "Profile and Owners Screens" "Interface: Technician profile and the directory of owners worked for." "Flutter" "Interface,UI"
                mobileNotifications = component "Notifications Screen" "Interface: Notices with the status of their alert; swipe to archive." "Flutter" "Interface,UI"
                mobileAdministration = component "Administration Home" "Interface: Summary, accounts and notices for the administrator." "Flutter" "Interface,UI"
                mobileStores = component "Application Stores" "Application: Session, orders, notifications and device command services, including the offline intervention queue." "Dart" "Application"
                mobileApiClient = component "Platform API Client" "Infrastructure: HTTP client with token refresh and error mapping." "Dart http" "Infrastructure"
                mobilePush = component "Push Messaging Adapter" "Infrastructure: Registers the FCM token and presents push notifications." "firebase_messaging" "Infrastructure"
                mobileGoogleSignIn = component "Google Sign-In ACL" "Infrastructure: Obtains Google ID tokens for the platform." "google_sign_in" "Infrastructure,ACL"
                mobileStorageAdapter = component "Local Storage Adapter" "Infrastructure: Keeps the session in secure storage and cached orders and pending interventions in preferences." "flutter_secure_storage, shared_preferences" "Infrastructure"
            }
            mobileStorage = container "Mobile Local Storage" "Secure session tokens, cached orders and pending offline interventions on the phone." "Android Keystore, SharedPreferences" "Database,Android"

            group "Platform API (Spring Boot modular monolith)" {
                iam = container "IAM Bounded Context" "Generic Bounded Context: accounts, roles (owner, technician, administrator), channel rules, JWT and refresh tokens, Google sign-in, legal consent and account suspension." "Java 26, Spring Boot 4 (module of the Platform API)" "Module,GenericContext,Spring" {
                    authenticationApi = component "Authentication API" "Interface: Sign-up, sign-in, Google sign-in, refresh, sign-out, session and legal consent endpoints." "Spring MVC" "Interface"
                    adminAccountsApi = component "Admin Accounts API" "Interface: Lists accounts and suspends or reactivates them (ADMIN_ROLE)." "Spring MVC" "Interface"
                    userCommandService = component "User Command Service" "Application Service: Registers and authenticates users, enforces the role of each channel, rotates refresh tokens and rejects suspended accounts." "Spring" "Application"
                    accountAdministrationService = component "Account Administration Service" "Application Service: Provisions the administrator from configuration and changes account status, revoking sessions." "Spring" "Application"
                    iamQueryService = component "IAM Query Services" "Application Service: Users, roles and administered account pages." "Spring" "Application"
                    userAggregate = component "User Aggregate" "Aggregate Root: Credentials, roles, auth provider, suspension and legal consents of an account." "Java" "DomainAggregate"
                    iamRepository = component "IAM Repository" "Infrastructure Service: Persists users, roles, refresh tokens and consents." "Spring Data JPA" "Infrastructure"
                    jwtTokenService = component "JWT Token Service" "Infrastructure Service: Issues and validates access tokens; bearer filter for every module." "Spring Security, JJWT" "Infrastructure"
                    googleTokenACL = component "Google Token ACL" "Anti-Corruption Layer: Verifies Google ID tokens and maps them to IceTrack identities." "Spring Security OAuth2" "Infrastructure,ACL"
                    iamFacade = component "IAM Context Facade" "Interface: Primitive-only ACL facade for other contexts (accounts, roles, counts)." "Java" "Interface,ACL"
                    iamProfilesACL = component "Profiles ACL" "Anti-Corruption Layer: Creates and reads the owner or technician profile of an account." "Java" "Infrastructure,ACL"
                }

                profiles = container "Profiles and Preferences Bounded Context" "Supporting Bounded Context: owner and technician profiles, dashboard configuration, technician directory and owner directory for technicians." "Java 26, Spring Boot 4 (module of the Platform API)" "Module,SupportingContext,Spring" {
                    profilesApi = component "Profiles API" "Interface: Owner and technician profiles, session context, dashboard configuration and both directories." "Spring MVC" "Interface"
                    profilesCommandService = component "Profile Command Services" "Application Service: Creates and updates owner and technician profiles and dashboard configuration." "Spring" "Application"
                    profilesQueryService = component "Profile Query Services" "Application Service: Searchable technician directory and owner directory with privacy rules and rate limit." "Spring" "Application"
                    technicianMetricsProjector = component "Technician Metrics Projector" "Application Service: CQRS read model of each technician's completed services and ratings." "Spring" "Application"
                    profileAggregates = component "Profile Aggregates" "Aggregate Root: OwnerProfile, TechnicianProfile and DashboardConfig." "Java" "DomainAggregate"
                    profilesRepository = component "Profiles Repository" "Infrastructure Service: Persists profiles, directory search text and dashboard configuration." "Spring Data JPA" "Infrastructure"
                    profilesFacade = component "Profiles Context Facade" "Interface: Primitive-only ACL facade (recipients, names, account holders)." "Java" "Interface,ACL"
                    profilesOutboundACL = component "Profiles Outbound ACL" "Anti-Corruption Layer: Reads IAM, Assets and Service Request facades." "Java" "Infrastructure,ACL"
                }

                assets = container "Assets Bounded Context" "Supporting Bounded Context: sites with verified addresses, refrigeration equipment, temperature thresholds and threshold change proposals." "Java 26, Spring Boot 4 (module of the Platform API)" "Module,SupportingContext,Spring" {
                    assetsApi = component "Assets API" "Interface: Sites, address validation, equipment, thresholds and threshold change requests." "Spring MVC" "Interface"
                    siteCommandService = component "Site Command Service" "Application Service: Validates addresses with signed tokens and registers and relocates sites." "Spring" "Application"
                    equipmentCommandService = component "Equipment Command Service" "Application Service: Registers equipment, changes thresholds, calibration and door policy, and records connectivity." "Spring" "Application"
                    thresholdChangeService = component "Threshold Change Request Service" "Application Service: Technician proposals approved, rejected, canceled or superseded by the owner." "Spring" "Application"
                    assetsQueryService = component "Assets Query Services" "Application Service: Sites, equipment with live status and proposals." "Spring" "Application"
                    assetsAggregates = component "Asset Aggregates" "Aggregate Root: Site, Equipment and ThresholdChangeRequest." "Java" "DomainAggregate"
                    assetsRepository = component "Assets Repository" "Infrastructure Service: Persists sites, equipment and proposals." "Spring Data JPA" "Infrastructure"
                    geocodingACL = component "Geocoding ACL" "Anti-Corruption Layer: Isolates the domain from Google Maps geocoding responses." "Java" "Infrastructure,ACL"
                    assetsFacade = component "Assets Context Facade" "Interface: Primitive-only ACL facade (equipment summaries, owners, thresholds, platform-wide equipment)." "Java" "Interface,ACL"
                    assetsOutboundACL = component "Assets Outbound ACL" "Anti-Corruption Layer: Reads Monitoring, Profiles and Service Request facades." "Java" "Infrastructure,ACL"
                    assetsEventPublisher = component "Assets Event Publisher" "Infrastructure Service: Publishes equipment, site and threshold integration events through the outbox." "Spring" "Infrastructure"
                }

                device = container "Device Management Bounded Context" "Supporting Bounded Context: device registration, pairing, credentials, edge configuration and remote commands to the devices." "Java 26, Spring Boot 4 (module of the Platform API)" "Module,SupportingContext,Spring" {
                    devicesApi = component "Devices API" "Interface: Register, pair, unpair and rotate device credentials." "Spring MVC" "Interface"
                    edgeConfigurationApi = component "Edge Configuration API" "Interface: Configuration the gateway polls (threshold, policy, calibration, grants) with ETag." "Spring MVC" "Interface"
                    remoteCommandsApi = component "Remote Commands API" "Interface: Apps give MAINTENANCE, BUZZER_MUTE or SIGNAL_TEST commands and follow them." "Spring MVC" "Interface"
                    edgeCommandsApi = component "Edge Commands API" "Interface: The gateway collects its commands and answers their results." "Spring MVC" "Interface"
                    deviceCommandService = component "Device Command Service" "Application Service: Device lifecycle and credentials." "Spring" "Application"
                    remoteCommandService = component "Remote Command Service" "Application Service: Authorizes the issuer (technician with an order in progress, or owner for the buzzer), delivers, records results and expires unanswered commands." "Spring" "Application"
                    deviceQueryService = component "Device Query Services" "Application Service: Devices, edge configuration and command status." "Spring" "Application"
                    deviceAggregates = component "Device Aggregates" "Aggregate Root: Device and RemoteCommand (PENDING, DELIVERED, APPLIED, REJECTED, EXPIRED)." "Java" "DomainAggregate"
                    deviceRepository = component "Device Repository" "Infrastructure Service: Persists devices, hashed credentials and remote commands." "Spring Data JPA" "Infrastructure"
                    deviceCredentialFilter = component "Device Credential Filter" "Infrastructure Service: Authenticates gateways and devices with the X-API-Key credential." "Spring Security" "Infrastructure"
                    deviceFacade = component "Device Context Facade" "Interface: Primitive-only ACL facade (paired device of a unit, linked device counts)." "Java" "Interface,ACL"
                    deviceOutboundACL = component "Device Outbound ACL" "Anti-Corruption Layer: Reads Assets, Monitoring, Service Request and owner data." "Java" "Infrastructure,ACL"
                }

                monitoring = container "Monitoring and Alerting Bounded Context" "Core Bounded Context: telemetry ingestion, alert policy and alert lifecycle, connectivity, maintenance windows, edge events and the live owner stream." "Java 26, Spring Boot 4 (module of the Platform API)" "Module,CoreContext,Spring" {
                    telemetryApi = component "Telemetry API" "Interface: Ingests aggregated batches from the gateway and serves history buckets." "Spring MVC" "Interface"
                    edgeEventsApi = component "Edge Events API" "Interface: Excursion, door, sensor fault, maintenance and DEVICE_LINK_LOST events from the gateway." "Spring MVC" "Interface"
                    alertsApi = component "Alerts API" "Interface: Alert queries, acknowledge, resolve and dismiss; alert policies; maintenance windows; dashboard summary." "Spring MVC" "Interface"
                    telemetryStreamApi = component "Telemetry Stream API" "Interface: Server-sent events stream of the owner (readings, alert changes, unread count) with short-lived tickets." "Spring MVC, SSE" "Interface"
                    sensorReadingService = component "Sensor Reading Service" "Application Service: Records readings idempotently, evaluates the alert policy and keeps light and door data." "Spring" "Application"
                    alertCommandService = component "Alert Command Service" "Application Service: Raises, acknowledges, resolves and dismisses alerts." "Spring" "Application"
                    edgeEventService = component "Edge Event Service" "Application Service: Applies edge events; a lost link marks the unit offline unless it is in maintenance." "Spring" "Application"
                    maintenanceWindowProcessor = component "Maintenance Window Processor" "Application Service: Opens, closes and expires maintenance windows from the app or the button." "Spring" "Application"
                    offlineDetectionScheduler = component "Offline Detection Scheduler" "Application Service: Every 10 seconds marks units silent for three 10-second windows as offline (with a distributed lock)." "Spring Scheduling" "Application"
                    monitoringQueryService = component "Monitoring Query Services" "Application Service: Alerts, readings, policies, windows and dashboard summary." "Spring" "Application"
                    monitoringAggregates = component "Monitoring Aggregates" "Aggregate Root: SensorReading, Alert, AlertPolicy, MaintenanceWindow and EdgeEvent." "Java" "DomainAggregate"
                    alertPolicyEvaluator = component "Alert Policy Evaluator" "Domain Service: Sustained excursion, hysteresis, door and sensor fault rules of the alert policy." "Java" "DomainService"
                    monitoringRepository = component "Monitoring Repository" "Infrastructure Service: Persists readings, buckets, alerts, policies, windows and events." "Spring Data JPA" "Infrastructure"
                    streamRegistry = component "Telemetry Stream Registry" "Infrastructure Service: Holds the owner SSE connections and dispatches after commit." "Spring, SSE" "Infrastructure"
                    monitoringEventPublisher = component "Monitoring Event Publisher" "Infrastructure Service: Publishes AlertRaised, AlertStatusChanged and maintenance window integration events." "Spring" "Infrastructure"
                    monitoringFacade = component "Monitoring Context Facade" "Interface: Primitive-only ACL facade (offline windows, active alerts, readings for reports)." "Java" "Interface,ACL"
                    monitoringOutboundACL = component "Monitoring Outbound ACL" "Anti-Corruption Layer: Reads Assets, Device, Profiles and Service Request facades." "Java" "Infrastructure,ACL"
                }

                serviceRequest = container "Service Request Bounded Context" "Core Bounded Context: service requests between owners and technicians, state machine, interventions, reviews and edge grants." "Java 26, Spring Boot 4 (module of the Platform API)" "Module,CoreContext,Spring" {
                    serviceRequestsApi = component "Service Requests API" "Interface: Create, list, assign, accept, reject, start, cancel; interventions; reviews; edge grant regeneration." "Spring MVC" "Interface"
                    serviceRequestCommandService = component "Service Request Command Service" "Application Service: Drives the PENDING, ACCEPTED, IN_PROGRESS, COMPLETED, REJECTED and CANCELED transitions and records interventions idempotently." "Spring" "Application"
                    reviewCommandService = component "Review Command Service" "Application Service: Ratings within the allowed period." "Spring" "Application"
                    serviceRequestQueryService = component "Service Request Query Services" "Application Service: Paged requests, interventions and reviews." "Spring" "Application"
                    serviceRequestAggregates = component "Service Request Aggregates" "Aggregate Root: ServiceRequest, Review and EdgeGrant." "Java" "DomainAggregate"
                    serviceRequestRepository = component "Service Request Repository" "Infrastructure Service: Persists requests, transitions, interventions, reviews and grants." "Spring Data JPA" "Infrastructure"
                    serviceRequestEventPublisher = component "Service Request Event Publisher" "Infrastructure Service: Publishes assignment, rejection, cancellation and completion events through the outbox." "Spring" "Infrastructure"
                    serviceRequestFacade = component "Service Request Context Facade" "Interface: Primitive-only ACL facade (requests in progress, technicians working on a unit, platform-wide requests)." "Java" "Interface,ACL"
                    serviceRequestOutboundACL = component "Service Request Outbound ACL" "Anti-Corruption Layer: Reads Assets, Monitoring and Profiles facades." "Java" "Infrastructure,ACL"
                }

                notifications = container "Notifications Bounded Context" "Supporting Bounded Context: recipients, localized notifications, inbox lifecycle that follows the source alert, device tokens and push delivery." "Java 26, Spring Boot 4 (module of the Platform API)" "Module,SupportingContext,Spring" {
                    notificationsApi = component "Notifications API" "Interface: Inbox, unread count, read, bulk read and archive; device tokens; technician broadcasts (owner and admin)." "Spring MVC" "Interface"
                    notificationEventListeners = component "Notification Event Listeners" "Interface: Consume alert, alert status, maintenance window, threshold and service request integration events." "Spring Events" "Interface"
                    notificationCommandService = component "Notification Command Service" "Application Service: Resolves recipients by role, composes localized messages, archives, and follows the source alert status." "Spring" "Application"
                    broadcastService = component "Technician Broadcast Service" "Application Service: General notices to every technician." "Spring" "Application"
                    notificationQueryService = component "Notification Query Service" "Application Service: Inbox pages and unread counts." "Spring" "Application"
                    notificationAggregates = component "Notification Aggregates" "Aggregate Root: Notification (unread, read, archived; source alert status) and DeviceToken." "Java" "DomainAggregate"
                    notificationRepository = component "Notification Repository" "Infrastructure Service: Persists notifications and device tokens." "Spring Data JPA" "Infrastructure"
                    pushGatewayACL = component "Push Gateway ACL" "Anti-Corruption Layer: Maps notifications to Firebase Cloud Messaging messages and topics." "Firebase Admin SDK" "Infrastructure,ACL"
                    notificationsOutboundACL = component "Notifications Outbound ACL" "Anti-Corruption Layer: Reads Assets, Profiles and Service Request facades." "Java" "Infrastructure,ACL"
                }

                reporting = container "Reporting and Analytics Bounded Context" "Supporting Bounded Context: asynchronous generation of cold-chain reports and indicators." "Java 26, Spring Boot 4 (module of the Platform API)" "Module,SupportingContext,Spring" {
                    reportsApi = component "Reports API" "Interface: Request, list, follow and download reports." "Spring MVC" "Interface"
                    reportCommandService = component "Report Command Service" "Application Service: Validates and queues report requests." "Spring" "Application"
                    reportGenerationWorker = component "Report Generation Worker" "Application Service: Generates queued reports asynchronously and cleans up files." "Spring Async" "Application"
                    reportQueryService = component "Report Query Service" "Application Service: Report status and download links." "Spring" "Application"
                    reportStrategies = component "Report Generation Strategies" "Domain Service: Temperature excursion, thermal exposure, equipment uptime, maintenance compliance, intervention and technician performance indicators." "Java" "DomainService"
                    reportAggregate = component "Report Aggregate" "Aggregate Root: Report request, state machine and file reference." "Java" "DomainAggregate"
                    reportRepository = component "Report Repository" "Infrastructure Service: Persists reports." "Spring Data JPA" "Infrastructure"
                    reportRenderers = component "Report Renderers" "Infrastructure Service: PDF, Excel and CSV rendering." "OpenPDF, Apache POI" "Infrastructure"
                    reportStorageACL = component "Report Storage ACL" "Anti-Corruption Layer: Stores and signs report files independently of the storage provider." "Google Cloud Storage client" "Infrastructure,ACL"
                    reportingOutboundACL = component "Reporting Outbound ACL" "Anti-Corruption Layer: Reads Assets, Monitoring, Profiles and Service Request facades." "Java" "Infrastructure,ACL"
                }

                administration = container "Administration Bounded Context" "Supporting Bounded Context: read-only supervision of the whole platform for the administrator." "Java 26, Spring Boot 4 (module of the Platform API)" "Module,SupportingContext,Spring" {
                    supervisionApi = component "Supervision API" "Interface: Platform summary, equipment, active alerts and service requests (ADMIN_ROLE)." "Spring MVC" "Interface"
                    supervisionQueryService = component "Supervision Query Service" "Application Service: Joins the platform-wide views of every context." "Spring" "Application"
                    platformServicesACL = component "Platform Services ACL" "Anti-Corruption Layer: Reads the IAM, Profiles, Assets, Monitoring and Service Request facades." "Java" "Infrastructure,ACL"
                }

                eventBus = container "Integration Event Bus" "In-process Spring application event bus with a JPA transactional outbox and dispatcher, so integration events survive a rollback or a restart." "Spring Events, JPA Outbox" "MessageBroker,Spring"
                platformDb = container "Platform Database" "Single relational database of the Platform API; each module owns its tables." "PostgreSQL 18" "Database,PostgreSQL"

            }

            edgeApi = container "Edge API" "Gateway software on the customer's site: receives readings over the local network, evaluates thresholds autonomously, signals the devices and synchronizes with the cloud." "Python 3.13, Flask, flask-openapi3" "Edge,Flask" {
                edgeTelemetryApi = component "Device Telemetry API" "Interface: Readings and button presses from the devices, answered with signaling directives." "Flask" "Interface"
                edgeLocalApi = component "Local Status and Command API" "Interface: Local device status and technician commands authorized with an edge grant (kept as on-site fallback)." "Flask" "Interface"
                edgeIamACL = component "Device IAM ACL" "Anti-Corruption Layer: Verifies device credentials and technician edge grants against the configuration cache." "Python" "Infrastructure,ACL"
                edgeReadingService = component "Reading Service" "Application Service: Stores readings idempotently and runs the control evaluation." "Python" "Application"
                edgeControlService = component "Edge Control Service" "Application Service: Excursions (immediate when the band changes under the temperature), door, sensor fault, maintenance windows with safety limit, button quota and device directives." "Python" "Application"
                edgeSupervisionService = component "Edge Supervision Service" "Application Service: Applies remote commands once per command_uid and reports devices that stopped sending readings (DEVICE_LINK_LOST)." "Python" "Application"
                edgeRuntimeState = component "Edge Runtime State" "Domain Aggregate: Per-device excursion, maintenance, door, buzzer and link state." "Python" "DomainAggregate"
                syncWorker = component "Synchronization Worker" "Application Service: Every 5 seconds polls configuration and commands; every 10 seconds forwards telemetry batches and events through the outbox with backoff." "Python thread" "Application"
                edgeRepositories = component "Edge Repositories" "Infrastructure Service: Readings, runtime state, outbox, configuration cache and action receipts." "peewee" "Infrastructure"
                cloudGatewayACL = component "Cloud Gateway ACL" "Anti-Corruption Layer: Maps the edge model to the Platform API contracts (telemetry, events, configuration, commands)." "Python urllib" "Infrastructure,ACL"
            }
            edgeDb = container "Edge Database" "Local readings, runtime state, outbox and cached configuration; at least 24 hours of buffering." "SQLite" "Database,SQLite"

            embeddedApp = container "Embedded Application" "Firmware of the ESP32 monitoring device." "C++, Arduino (ESP32)" "IoT,ESP32" {
                iceTrackDevice = component "IceTrack Device" "Application Service: Main loop that samples sensors every 10 seconds and coordinates uplink, signaling and the button." "C++" "Application"
                edgeUplink = component "Edge Uplink" "Application Service: Sends readings and button presses with backoff, buffers readings and applies directives; detects a lost link and forwards offline maintenance." "C++" "Application"
                statusSignaler = component "Status Signaler" "Domain Service: Decides the indication (signal test, maintenance, no link, excursion, normal), buzzer mute and press acknowledgement." "C++" "DomainService"
                deviceCommands = component "Device Commands" "Domain Aggregate: Directives received from the gateway and the local maintenance override." "C++" "DomainAggregate"
                edgeGatewayClient = component "Edge Gateway Client ACL" "Anti-Corruption Layer: HTTP(S) client and JSON mapping of the Edge API contract." "HTTPClient, ArduinoJson" "Infrastructure,ACL"
                sensorDrivers = component "Sensor Drivers" "Infrastructure: DHT, light level and PIR readings with calibration." "C++" "Infrastructure"
                outputDrivers = component "Output Drivers" "Infrastructure: WS2812 status strip, buzzer and 16x2 LCD status display." "C++" "Infrastructure"
                maintenanceButton = component "Maintenance Button" "Infrastructure: Debounced short press and 3-second hold detection." "C++" "Infrastructure"
            }
        }

        // People and channels
        visitor -> iceTrack.landingPage "Learns about IceTrack and follows the calls to action" "HTTPS"
        visitor -> iceTrack.webApp.webIam "Signs up as an owner" "HTTPS"
        owner -> iceTrack.webApp.webMonitoring "Monitors equipment, handles alerts and silences the buzzer"
        owner -> iceTrack.webApp.webAssets "Manages sites, equipment, thresholds and proposals"
        owner -> iceTrack.webApp.webService "Requests and follows service"
        owner -> iceTrack.webApp.webNotifications "Reads, archives and acknowledges from notifications"
        owner -> iceTrack.webApp.webReporting "Generates cold-chain reports"
        owner -> iceTrack.webApp.webProfiles "Manages profile and searches technicians"
        owner -> iceTrack.webApp.webDevice "Pairs devices"
        owner -> iceTrack.webApp.webIam "Signs in with password or Google"
        technician -> iceTrack.mobileApp.mobileOrders "Serves orders and records interventions"
        technician -> iceTrack.mobileApp.mobileDeviceTools "Toggles maintenance, mutes the buzzer and tests signaling"
        technician -> iceTrack.mobileApp.mobileMonitoring "Checks telemetry and alerts in the field"
        technician -> iceTrack.mobileApp.mobileAssets "Proposes threshold changes"
        technician -> iceTrack.mobileApp.mobileProfiles "Manages profile and finds owners"
        technician -> iceTrack.mobileApp.mobileNotifications "Reviews notices"
        technician -> iceTrack.mobileApp.mobileIam "Signs in with Google or password"
        technician -> sensorHardware "Holds the maintenance button and observes the LED, LCD and buzzer" "On site"
        administrator -> iceTrack.webApp.webAdministration "Supervises the platform and manages accounts"
        administrator -> iceTrack.mobileApp.mobileAdministration "Supervises the platform from the phone"
        iceTrack.landingPage -> iceTrack.webApp "Links to sign-in and sign-up" "HTTPS"

        // Web application
        iceTrack.webApp.webIam -> iceTrack.webApp.webStores "Uses"
        iceTrack.webApp.webProfiles -> iceTrack.webApp.webStores "Uses"
        iceTrack.webApp.webAssets -> iceTrack.webApp.webStores "Uses"
        iceTrack.webApp.webDevice -> iceTrack.webApp.webStores "Uses"
        iceTrack.webApp.webMonitoring -> iceTrack.webApp.webStores "Uses"
        iceTrack.webApp.webService -> iceTrack.webApp.webStores "Uses"
        iceTrack.webApp.webNotifications -> iceTrack.webApp.webStores "Uses"
        iceTrack.webApp.webReporting -> iceTrack.webApp.webStores "Uses"
        iceTrack.webApp.webAdministration -> iceTrack.webApp.webStores "Uses"
        iceTrack.webApp.webStores -> iceTrack.webApp.webApiClient "Calls through ports"
        iceTrack.webApp.webStores -> iceTrack.webApp.webStreamClient "Watches live events"
        iceTrack.webApp.webAssets -> googleMaps "Loads Places autocomplete and site maps" "HTTPS, Maps JavaScript API"
        iceTrack.webApp.webIam -> googleIdentity "Obtains a Google ID token" "HTTPS, Google Identity Services"
        iceTrack.webApp.webApiClient -> iceTrack.iam.authenticationApi "Signs in, refreshes and accepts legal documents" "HTTPS/JSON"
        iceTrack.webApp.webApiClient -> iceTrack.iam.adminAccountsApi "Lists, suspends and reactivates accounts" "HTTPS/JSON"
        iceTrack.webApp.webApiClient -> iceTrack.profiles.profilesApi "Reads and updates profiles, dashboard and technician directory" "HTTPS/JSON"
        iceTrack.webApp.webApiClient -> iceTrack.assets.assetsApi "Manages sites, equipment, thresholds and proposals" "HTTPS/JSON"
        iceTrack.webApp.webApiClient -> iceTrack.device.devicesApi "Pairs devices and rotates credentials" "HTTPS/JSON"
        iceTrack.webApp.webApiClient -> iceTrack.device.remoteCommandsApi "Mutes the buzzer during an excursion" "HTTPS/JSON"
        iceTrack.webApp.webApiClient -> iceTrack.monitoring.alertsApi "Handles alerts, policies and windows" "HTTPS/JSON"
        iceTrack.webApp.webApiClient -> iceTrack.monitoring.telemetryApi "Reads telemetry history" "HTTPS/JSON"
        iceTrack.webApp.webStreamClient -> iceTrack.monitoring.telemetryStreamApi "Receives readings, alert changes and unread counts" "HTTPS, SSE"
        iceTrack.webApp.webApiClient -> iceTrack.serviceRequest.serviceRequestsApi "Creates, assigns, cancels and reviews requests" "HTTPS/JSON"
        iceTrack.webApp.webApiClient -> iceTrack.notifications.notificationsApi "Reads, archives and sends technician notices" "HTTPS/JSON"
        iceTrack.webApp.webApiClient -> iceTrack.reporting.reportsApi "Requests and downloads reports" "HTTPS/JSON"
        iceTrack.webApp.webApiClient -> iceTrack.administration.supervisionApi "Reads platform-wide supervision views" "HTTPS/JSON"

        // Mobile application
        iceTrack.mobileApp.mobileIam -> iceTrack.mobileApp.mobileStores "Uses"
        iceTrack.mobileApp.mobileOrders -> iceTrack.mobileApp.mobileStores "Uses"
        iceTrack.mobileApp.mobileMonitoring -> iceTrack.mobileApp.mobileStores "Uses"
        iceTrack.mobileApp.mobileDeviceTools -> iceTrack.mobileApp.mobileStores "Gives device commands and polls their outcome"
        iceTrack.mobileApp.mobileAssets -> iceTrack.mobileApp.mobileStores "Uses"
        iceTrack.mobileApp.mobileProfiles -> iceTrack.mobileApp.mobileStores "Uses"
        iceTrack.mobileApp.mobileNotifications -> iceTrack.mobileApp.mobileStores "Uses"
        iceTrack.mobileApp.mobileAdministration -> iceTrack.mobileApp.mobileApiClient "Calls the administration API"
        iceTrack.mobileApp.mobileStores -> iceTrack.mobileApp.mobileApiClient "Calls the Platform API"
        iceTrack.mobileApp.mobileStores -> iceTrack.mobileApp.mobileStorageAdapter "Keeps the session, cached orders and pending interventions"
        iceTrack.mobileApp.mobileStores -> iceTrack.mobileApp.mobilePush "Registers for push and opens tapped notices"
        iceTrack.mobileApp.mobileIam -> iceTrack.mobileApp.mobileGoogleSignIn "Signs in with Google"
        iceTrack.mobileApp.mobileGoogleSignIn -> googleIdentity "Obtains a Google ID token" "HTTPS"
        iceTrack.mobileApp.mobileStorageAdapter -> iceTrack.mobileStorage "Reads and writes" "Keystore, SharedPreferences"
        iceTrack.mobileApp.mobilePush -> firebaseMessaging "Registers the device token and receives push messages" "FCM"
        iceTrack.mobileApp.mobileOrders -> googleMaps "Opens navigation to the site" "Maps URL"
        iceTrack.mobileApp.mobileApiClient -> iceTrack.iam.authenticationApi "Signs in, refreshes and accepts legal documents" "HTTPS/JSON"
        iceTrack.mobileApp.mobileApiClient -> iceTrack.iam.adminAccountsApi "Suspends and reactivates accounts" "HTTPS/JSON"
        iceTrack.mobileApp.mobileApiClient -> iceTrack.profiles.profilesApi "Reads the profile and the owner directory" "HTTPS/JSON"
        iceTrack.mobileApp.mobileApiClient -> iceTrack.assets.assetsApi "Reads equipment and proposes thresholds" "HTTPS/JSON"
        iceTrack.mobileApp.mobileApiClient -> iceTrack.device.remoteCommandsApi "Gives and follows maintenance, buzzer and signal test commands" "HTTPS/JSON"
        iceTrack.mobileApp.mobileApiClient -> iceTrack.monitoring.alertsApi "Reads alerts" "HTTPS/JSON"
        iceTrack.mobileApp.mobileApiClient -> iceTrack.monitoring.telemetryApi "Reads telemetry" "HTTPS/JSON"
        iceTrack.mobileApp.mobileApiClient -> iceTrack.serviceRequest.serviceRequestsApi "Accepts, starts, rejects orders and records interventions" "HTTPS/JSON"
        iceTrack.mobileApp.mobileApiClient -> iceTrack.notifications.notificationsApi "Reads and archives notices, registers the device token" "HTTPS/JSON"
        iceTrack.mobileApp.mobileApiClient -> iceTrack.administration.supervisionApi "Reads the platform summary" "HTTPS/JSON"

        // IAM
        iceTrack.iam.authenticationApi -> iceTrack.iam.userCommandService "Invokes"
        iceTrack.iam.adminAccountsApi -> iceTrack.iam.accountAdministrationService "Invokes status changes"
        iceTrack.iam.adminAccountsApi -> iceTrack.iam.iamQueryService "Invokes account queries"
        iceTrack.iam.userCommandService -> iceTrack.iam.userAggregate "Creates and validates"
        iceTrack.iam.userCommandService -> iceTrack.iam.iamRepository "Loads and stores"
        iceTrack.iam.userCommandService -> iceTrack.iam.jwtTokenService "Issues access tokens"
        iceTrack.iam.userCommandService -> iceTrack.iam.googleTokenACL "Verifies Google ID tokens"
        iceTrack.iam.userCommandService -> iceTrack.iam.iamProfilesACL "Creates the profile of a new account"
        iceTrack.iam.accountAdministrationService -> iceTrack.iam.userAggregate "Suspends or reactivates"
        iceTrack.iam.accountAdministrationService -> iceTrack.iam.iamRepository "Stores status and revokes refresh tokens"
        iceTrack.iam.iamQueryService -> iceTrack.iam.iamRepository "Reads"
        iceTrack.iam.iamQueryService -> iceTrack.iam.iamProfilesACL "Reads account holders"
        iceTrack.iam.iamFacade -> iceTrack.iam.iamQueryService "Delegates"
        iceTrack.iam.googleTokenACL -> googleIdentity "Fetches signing keys to verify ID tokens" "HTTPS, JWKS"
        iceTrack.iam.iamProfilesACL -> iceTrack.profiles.profilesFacade "Creates and reads profiles"
        iceTrack.iam.iamRepository -> iceTrack.platformDb "Reads and writes users, roles, tokens, consents" "JDBC"

        // Profiles
        iceTrack.profiles.profilesApi -> iceTrack.profiles.profilesCommandService "Invokes"
        iceTrack.profiles.profilesApi -> iceTrack.profiles.profilesQueryService "Invokes"
        iceTrack.profiles.profilesCommandService -> iceTrack.profiles.profileAggregates "Creates and updates"
        iceTrack.profiles.profilesCommandService -> iceTrack.profiles.profilesRepository "Stores"
        iceTrack.profiles.profilesQueryService -> iceTrack.profiles.profilesRepository "Searches"
        iceTrack.profiles.profilesQueryService -> iceTrack.profiles.profilesOutboundACL "Checks work relationships"
        iceTrack.profiles.technicianMetricsProjector -> iceTrack.eventBus "Consumes completion and review events"
        iceTrack.profiles.technicianMetricsProjector -> iceTrack.profiles.profilesRepository "Updates the read model"
        iceTrack.profiles.profilesFacade -> iceTrack.profiles.profilesQueryService "Delegates"
        iceTrack.profiles.profilesOutboundACL -> iceTrack.iam.iamFacade "Reads accounts"
        iceTrack.profiles.profilesOutboundACL -> iceTrack.assets.assetsFacade "Reads sites"
        iceTrack.profiles.profilesOutboundACL -> iceTrack.serviceRequest.serviceRequestFacade "Reads engagements"
        iceTrack.profiles.profilesRepository -> iceTrack.platformDb "Reads and writes" "JDBC"

        // Assets
        iceTrack.assets.assetsApi -> iceTrack.assets.siteCommandService "Invokes"
        iceTrack.assets.assetsApi -> iceTrack.assets.equipmentCommandService "Invokes"
        iceTrack.assets.assetsApi -> iceTrack.assets.thresholdChangeService "Invokes"
        iceTrack.assets.assetsApi -> iceTrack.assets.assetsQueryService "Invokes"
        iceTrack.assets.siteCommandService -> iceTrack.assets.geocodingACL "Verifies addresses"
        iceTrack.assets.siteCommandService -> iceTrack.assets.assetsAggregates "Creates and relocates sites"
        iceTrack.assets.equipmentCommandService -> iceTrack.assets.assetsAggregates "Registers equipment and changes thresholds"
        iceTrack.assets.thresholdChangeService -> iceTrack.assets.assetsAggregates "Approves, rejects and supersedes proposals"
        iceTrack.assets.siteCommandService -> iceTrack.assets.assetsRepository "Stores"
        iceTrack.assets.equipmentCommandService -> iceTrack.assets.assetsRepository "Stores"
        iceTrack.assets.thresholdChangeService -> iceTrack.assets.assetsRepository "Stores"
        iceTrack.assets.thresholdChangeService -> iceTrack.assets.assetsOutboundACL "Checks the technician's order"
        iceTrack.assets.assetsQueryService -> iceTrack.assets.assetsRepository "Reads"
        iceTrack.assets.assetsQueryService -> iceTrack.assets.assetsOutboundACL "Reads live status"
        iceTrack.assets.equipmentCommandService -> iceTrack.assets.assetsEventPublisher "Publishes threshold and connectivity changes"
        iceTrack.assets.thresholdChangeService -> iceTrack.assets.assetsEventPublisher "Publishes proposal outcomes"
        iceTrack.assets.assetsEventPublisher -> iceTrack.eventBus "Publishes integration events"
        iceTrack.assets.assetsFacade -> iceTrack.assets.assetsQueryService "Delegates"
        iceTrack.assets.assetsOutboundACL -> iceTrack.monitoring.monitoringFacade "Reads offline windows and alerts"
        iceTrack.assets.assetsOutboundACL -> iceTrack.serviceRequest.serviceRequestFacade "Reads orders in progress"
        iceTrack.assets.assetsOutboundACL -> iceTrack.profiles.profilesFacade "Reads owners"
        iceTrack.assets.geocodingACL -> googleMaps "Geocodes and validates addresses" "HTTPS, Geocoding API"
        iceTrack.assets.assetsRepository -> iceTrack.platformDb "Reads and writes" "JDBC"

        // Device Management
        iceTrack.device.devicesApi -> iceTrack.device.deviceCommandService "Invokes"
        iceTrack.device.devicesApi -> iceTrack.device.deviceQueryService "Invokes"
        iceTrack.device.edgeConfigurationApi -> iceTrack.device.deviceQueryService "Builds the edge configuration"
        iceTrack.device.remoteCommandsApi -> iceTrack.device.remoteCommandService "Issues commands"
        iceTrack.device.remoteCommandsApi -> iceTrack.device.deviceQueryService "Follows commands"
        iceTrack.device.edgeCommandsApi -> iceTrack.device.remoteCommandService "Collects commands and records results"
        iceTrack.device.edgeCommandsApi -> iceTrack.device.deviceCredentialFilter "Authenticated by"
        iceTrack.device.edgeConfigurationApi -> iceTrack.device.deviceCredentialFilter "Authenticated by"
        iceTrack.device.deviceCommandService -> iceTrack.device.deviceAggregates "Pairs, unpairs and rotates credentials"
        iceTrack.device.remoteCommandService -> iceTrack.device.deviceAggregates "Issues, delivers, completes and expires"
        iceTrack.device.remoteCommandService -> iceTrack.device.deviceOutboundACL "Checks the order in progress and the owner"
        iceTrack.device.deviceCommandService -> iceTrack.device.deviceRepository "Stores"
        iceTrack.device.remoteCommandService -> iceTrack.device.deviceRepository "Stores"
        iceTrack.device.deviceQueryService -> iceTrack.device.deviceRepository "Reads"
        iceTrack.device.deviceQueryService -> iceTrack.device.deviceOutboundACL "Reads thresholds, policy and grants"
        iceTrack.device.deviceFacade -> iceTrack.device.deviceQueryService "Delegates"
        iceTrack.device.deviceOutboundACL -> iceTrack.assets.assetsFacade "Reads equipment and thresholds"
        iceTrack.device.deviceOutboundACL -> iceTrack.monitoring.monitoringFacade "Reads alert policy"
        iceTrack.device.deviceOutboundACL -> iceTrack.serviceRequest.serviceRequestFacade "Reads orders in progress and edge grants"
        iceTrack.device.deviceRepository -> iceTrack.platformDb "Reads and writes" "JDBC"

        // Monitoring and Alerting
        iceTrack.monitoring.telemetryApi -> iceTrack.monitoring.sensorReadingService "Ingests batches"
        iceTrack.monitoring.telemetryApi -> iceTrack.monitoring.monitoringQueryService "Reads history"
        iceTrack.monitoring.edgeEventsApi -> iceTrack.monitoring.edgeEventService "Applies events"
        iceTrack.monitoring.alertsApi -> iceTrack.monitoring.alertCommandService "Acknowledges, resolves and dismisses"
        iceTrack.monitoring.alertsApi -> iceTrack.monitoring.monitoringQueryService "Reads alerts, policies, windows and summary"
        iceTrack.monitoring.telemetryStreamApi -> iceTrack.monitoring.streamRegistry "Registers owner streams"
        iceTrack.monitoring.sensorReadingService -> iceTrack.monitoring.monitoringAggregates "Records readings"
        iceTrack.monitoring.sensorReadingService -> iceTrack.monitoring.alertPolicyEvaluator "Evaluates the policy"
        iceTrack.monitoring.alertPolicyEvaluator -> iceTrack.monitoring.alertCommandService "Raises and resolves alerts"
        iceTrack.monitoring.edgeEventService -> iceTrack.monitoring.alertCommandService "Raises excursion, door, fault and offline alerts"
        iceTrack.monitoring.edgeEventService -> iceTrack.monitoring.maintenanceWindowProcessor "Opens and closes windows"
        iceTrack.monitoring.edgeEventService -> iceTrack.monitoring.monitoringOutboundACL "Marks the unit offline on a lost link"
        iceTrack.monitoring.offlineDetectionScheduler -> iceTrack.monitoring.alertCommandService "Raises DEVICE_OFFLINE alerts"
        iceTrack.monitoring.offlineDetectionScheduler -> iceTrack.monitoring.monitoringOutboundACL "Records connectivity"
        iceTrack.monitoring.alertCommandService -> iceTrack.monitoring.monitoringAggregates "Changes alert status"
        iceTrack.monitoring.maintenanceWindowProcessor -> iceTrack.monitoring.monitoringAggregates "Changes windows"
        iceTrack.monitoring.sensorReadingService -> iceTrack.monitoring.monitoringRepository "Stores"
        iceTrack.monitoring.alertCommandService -> iceTrack.monitoring.monitoringRepository "Stores"
        iceTrack.monitoring.maintenanceWindowProcessor -> iceTrack.monitoring.monitoringRepository "Stores"
        iceTrack.monitoring.monitoringQueryService -> iceTrack.monitoring.monitoringRepository "Reads"
        iceTrack.monitoring.alertCommandService -> iceTrack.monitoring.monitoringEventPublisher "Publishes AlertRaised and AlertStatusChanged"
        iceTrack.monitoring.maintenanceWindowProcessor -> iceTrack.monitoring.monitoringEventPublisher "Publishes window events"
        iceTrack.monitoring.monitoringEventPublisher -> iceTrack.eventBus "Publishes integration events"
        iceTrack.monitoring.monitoringEventPublisher -> iceTrack.monitoring.streamRegistry "Pushes readings and alert changes after commit"
        iceTrack.monitoring.monitoringFacade -> iceTrack.monitoring.monitoringQueryService "Delegates"
        iceTrack.monitoring.monitoringOutboundACL -> iceTrack.assets.assetsFacade "Reads monitored equipment and records connectivity"
        iceTrack.monitoring.monitoringOutboundACL -> iceTrack.device.deviceFacade "Resolves devices"
        iceTrack.monitoring.monitoringOutboundACL -> iceTrack.profiles.profilesFacade "Resolves stream owners"
        iceTrack.monitoring.monitoringOutboundACL -> iceTrack.serviceRequest.serviceRequestFacade "Attributes windows to orders"
        iceTrack.monitoring.monitoringRepository -> iceTrack.platformDb "Reads and writes" "JDBC"

        // Service Request
        iceTrack.serviceRequest.serviceRequestsApi -> iceTrack.serviceRequest.serviceRequestCommandService "Invokes transitions and interventions"
        iceTrack.serviceRequest.serviceRequestsApi -> iceTrack.serviceRequest.reviewCommandService "Invokes reviews"
        iceTrack.serviceRequest.serviceRequestsApi -> iceTrack.serviceRequest.serviceRequestQueryService "Invokes queries"
        iceTrack.serviceRequest.serviceRequestCommandService -> iceTrack.serviceRequest.serviceRequestAggregates "Applies the state machine and edge grants"
        iceTrack.serviceRequest.reviewCommandService -> iceTrack.serviceRequest.serviceRequestAggregates "Records reviews"
        iceTrack.serviceRequest.serviceRequestCommandService -> iceTrack.serviceRequest.serviceRequestRepository "Stores"
        iceTrack.serviceRequest.reviewCommandService -> iceTrack.serviceRequest.serviceRequestRepository "Stores"
        iceTrack.serviceRequest.serviceRequestQueryService -> iceTrack.serviceRequest.serviceRequestRepository "Reads"
        iceTrack.serviceRequest.serviceRequestCommandService -> iceTrack.serviceRequest.serviceRequestOutboundACL "Checks equipment, alerts and profiles"
        iceTrack.serviceRequest.serviceRequestCommandService -> iceTrack.serviceRequest.serviceRequestEventPublisher "Publishes transitions"
        iceTrack.serviceRequest.serviceRequestEventPublisher -> iceTrack.eventBus "Publishes integration events"
        iceTrack.eventBus -> iceTrack.serviceRequest.serviceRequestCommandService "Delivers maintenance window events to link them to orders"
        iceTrack.serviceRequest.serviceRequestFacade -> iceTrack.serviceRequest.serviceRequestQueryService "Delegates"
        iceTrack.serviceRequest.serviceRequestOutboundACL -> iceTrack.assets.assetsFacade "Reads equipment"
        iceTrack.serviceRequest.serviceRequestOutboundACL -> iceTrack.monitoring.monitoringFacade "Reads alerts"
        iceTrack.serviceRequest.serviceRequestOutboundACL -> iceTrack.profiles.profilesFacade "Reads profiles"
        iceTrack.serviceRequest.serviceRequestRepository -> iceTrack.platformDb "Reads and writes" "JDBC"

        // Notifications
        iceTrack.eventBus -> iceTrack.notifications.notificationEventListeners "Delivers alert, alert status, window, threshold and order events"
        iceTrack.notifications.notificationEventListeners -> iceTrack.notifications.notificationCommandService "Creates notifications and follows the source alert"
        iceTrack.notifications.notificationsApi -> iceTrack.notifications.notificationCommandService "Reads, archives and registers device tokens"
        iceTrack.notifications.notificationsApi -> iceTrack.notifications.notificationQueryService "Reads the inbox and counts"
        iceTrack.notifications.notificationsApi -> iceTrack.notifications.broadcastService "Sends technician notices"
        iceTrack.notifications.notificationCommandService -> iceTrack.notifications.notificationAggregates "Creates, reads, archives and follows alerts"
        iceTrack.notifications.notificationCommandService -> iceTrack.notifications.notificationRepository "Stores"
        iceTrack.notifications.notificationQueryService -> iceTrack.notifications.notificationRepository "Reads"
        iceTrack.notifications.notificationCommandService -> iceTrack.notifications.notificationsOutboundACL "Resolves recipients and names"
        iceTrack.notifications.notificationCommandService -> iceTrack.notifications.pushGatewayACL "Sends push messages"
        iceTrack.notifications.broadcastService -> iceTrack.notifications.pushGatewayACL "Sends to the technicians topic"
        iceTrack.notifications.notificationCommandService -> iceTrack.eventBus "Publishes NotificationCreated and UnreadCountChanged"
        iceTrack.eventBus -> iceTrack.monitoring.streamRegistry "Delivers unread count changes to the owner stream"
        iceTrack.notifications.notificationsOutboundACL -> iceTrack.assets.assetsFacade "Reads equipment and owners"
        iceTrack.notifications.notificationsOutboundACL -> iceTrack.profiles.profilesFacade "Reads recipients and languages"
        iceTrack.notifications.notificationsOutboundACL -> iceTrack.serviceRequest.serviceRequestFacade "Reads technicians working on a unit"
        iceTrack.notifications.pushGatewayACL -> firebaseMessaging "Sends push notifications" "HTTPS, FCM HTTP v1"
        iceTrack.notifications.notificationRepository -> iceTrack.platformDb "Reads and writes" "JDBC"

        // Reporting
        iceTrack.reporting.reportsApi -> iceTrack.reporting.reportCommandService "Requests reports"
        iceTrack.reporting.reportsApi -> iceTrack.reporting.reportQueryService "Follows and downloads"
        iceTrack.reporting.reportCommandService -> iceTrack.reporting.reportAggregate "Creates"
        iceTrack.reporting.reportCommandService -> iceTrack.reporting.reportRepository "Stores"
        iceTrack.reporting.reportGenerationWorker -> iceTrack.reporting.reportStrategies "Computes indicators"
        iceTrack.reporting.reportGenerationWorker -> iceTrack.reporting.reportRenderers "Renders files"
        iceTrack.reporting.reportGenerationWorker -> iceTrack.reporting.reportStorageACL "Stores files"
        iceTrack.reporting.reportGenerationWorker -> iceTrack.reporting.reportAggregate "Completes or fails"
        iceTrack.reporting.reportGenerationWorker -> iceTrack.reporting.reportRepository "Updates"
        iceTrack.reporting.reportStrategies -> iceTrack.reporting.reportingOutboundACL "Reads readings, alerts, windows and interventions"
        iceTrack.reporting.reportQueryService -> iceTrack.reporting.reportRepository "Reads"
        iceTrack.reporting.reportQueryService -> iceTrack.reporting.reportStorageACL "Signs download links"
        iceTrack.reporting.reportingOutboundACL -> iceTrack.assets.assetsFacade "Reads equipment"
        iceTrack.reporting.reportingOutboundACL -> iceTrack.monitoring.monitoringFacade "Reads telemetry and alerts"
        iceTrack.reporting.reportingOutboundACL -> iceTrack.profiles.profilesFacade "Reads profiles"
        iceTrack.reporting.reportingOutboundACL -> iceTrack.serviceRequest.serviceRequestFacade "Reads interventions"
        iceTrack.reporting.reportStorageACL -> googleCloudStorage "Uploads files and signs URLs" "HTTPS"
        iceTrack.reporting.reportRepository -> iceTrack.platformDb "Reads and writes" "JDBC"

        // Administration
        iceTrack.administration.supervisionApi -> iceTrack.administration.supervisionQueryService "Invokes"
        iceTrack.administration.supervisionQueryService -> iceTrack.administration.platformServicesACL "Reads platform-wide data"
        iceTrack.administration.platformServicesACL -> iceTrack.iam.iamFacade "Counts accounts"
        iceTrack.administration.platformServicesACL -> iceTrack.profiles.profilesFacade "Reads owner names"
        iceTrack.administration.platformServicesACL -> iceTrack.assets.assetsFacade "Reads all equipment and sites"
        iceTrack.administration.platformServicesACL -> iceTrack.monitoring.monitoringFacade "Reads active alerts"
        iceTrack.administration.platformServicesACL -> iceTrack.serviceRequest.serviceRequestFacade "Reads platform requests"

        // Integration event bus
        iceTrack.eventBus -> iceTrack.platformDb "Stores the outbox" "JDBC"
        iceTrack.eventBus -> iceTrack.assets.equipmentCommandService "Delivers connectivity and alert events"
        iceTrack.eventBus -> iceTrack.monitoring.sensorReadingService "Delivers threshold and policy changes"
        iceTrack.eventBus -> iceTrack.device.deviceCommandService "Delivers equipment events"

        // Edge API
        iceTrack.edgeApi.edgeTelemetryApi -> iceTrack.edgeApi.edgeIamACL "Verifies device credentials"
        iceTrack.edgeApi.edgeLocalApi -> iceTrack.edgeApi.edgeIamACL "Verifies technician edge grants"
        iceTrack.edgeApi.edgeTelemetryApi -> iceTrack.edgeApi.edgeReadingService "Records readings and button presses"
        iceTrack.edgeApi.edgeLocalApi -> iceTrack.edgeApi.edgeControlService "Applies local commands"
        iceTrack.edgeApi.edgeReadingService -> iceTrack.edgeApi.edgeControlService "Evaluates each reading"
        iceTrack.edgeApi.edgeControlService -> iceTrack.edgeApi.edgeRuntimeState "Updates excursion, door, maintenance and link state"
        iceTrack.edgeApi.edgeSupervisionService -> iceTrack.edgeApi.edgeControlService "Applies remote commands"
        iceTrack.edgeApi.edgeSupervisionService -> iceTrack.edgeApi.edgeRuntimeState "Detects silent devices"
        iceTrack.edgeApi.syncWorker -> iceTrack.edgeApi.edgeSupervisionService "Runs every tick"
        iceTrack.edgeApi.syncWorker -> iceTrack.edgeApi.cloudGatewayACL "Forwards telemetry and events, polls configuration and commands"
        iceTrack.edgeApi.edgeReadingService -> iceTrack.edgeApi.edgeRepositories "Stores readings and outbox entries"
        iceTrack.edgeApi.edgeControlService -> iceTrack.edgeApi.edgeRepositories "Stores runtime state and receipts"
        iceTrack.edgeApi.syncWorker -> iceTrack.edgeApi.edgeRepositories "Reads the outbox and caches configuration"
        iceTrack.edgeApi.edgeIamACL -> iceTrack.edgeApi.edgeRepositories "Reads cached credentials and grants"
        iceTrack.edgeApi.edgeRepositories -> iceTrack.edgeDb "Reads and writes" "SQLite"
        iceTrack.edgeApi.cloudGatewayACL -> iceTrack.monitoring.telemetryApi "Forwards aggregated telemetry batches every 10 seconds" "HTTPS/JSON, X-API-Key"
        iceTrack.edgeApi.cloudGatewayACL -> iceTrack.monitoring.edgeEventsApi "Reports excursion, door, fault, maintenance and DEVICE_LINK_LOST events" "HTTPS/JSON, X-API-Key"
        iceTrack.edgeApi.cloudGatewayACL -> iceTrack.device.edgeConfigurationApi "Polls configuration every 5 seconds" "HTTPS/JSON, ETag"
        iceTrack.edgeApi.cloudGatewayACL -> iceTrack.device.edgeCommandsApi "Collects remote commands and answers results" "HTTPS/JSON, X-API-Key"

        // Embedded application
        iceTrack.embeddedApp.iceTrackDevice -> iceTrack.embeddedApp.sensorDrivers "Samples every 10 seconds"
        iceTrack.embeddedApp.iceTrackDevice -> iceTrack.embeddedApp.edgeUplink "Sends readings and presses"
        iceTrack.embeddedApp.iceTrackDevice -> iceTrack.embeddedApp.maintenanceButton "Reads presses"
        iceTrack.embeddedApp.iceTrackDevice -> iceTrack.embeddedApp.statusSignaler "Updates the indication"
        iceTrack.embeddedApp.edgeUplink -> iceTrack.embeddedApp.deviceCommands "Applies directives and the offline maintenance override"
        iceTrack.embeddedApp.edgeUplink -> iceTrack.embeddedApp.edgeGatewayClient "Posts readings and presses"
        iceTrack.embeddedApp.statusSignaler -> iceTrack.embeddedApp.deviceCommands "Reads directives"
        iceTrack.embeddedApp.statusSignaler -> iceTrack.embeddedApp.outputDrivers "Drives LED, buzzer and LCD"
        iceTrack.embeddedApp.sensorDrivers -> sensorHardware "Reads DHT, light and PIR" "GPIO"
        iceTrack.embeddedApp.outputDrivers -> sensorHardware "Drives WS2812, buzzer and LCD" "GPIO, I2C"
        iceTrack.embeddedApp.maintenanceButton -> sensorHardware "Reads the button" "GPIO"
        iceTrack.embeddedApp.edgeGatewayClient -> iceTrack.edgeApi.edgeTelemetryApi "Sends readings and button presses; receives directives" "HTTP(S)/JSON over the site LAN, X-API-Key"

        deploymentEnvironment "Production" {
            deploymentNode "Railway" "Managed container platform." "Railway (US East)" "Railway" {
                deploymentNode "Platform-IceTrack_IoT service" "platform-icetrackiot-production.up.railway.app, deployed from GitHub on every push." "Docker, Eclipse Temurin 26 JRE" "Docker" {
                    containerInstance iceTrack.iam
                    containerInstance iceTrack.profiles
                    containerInstance iceTrack.assets
                    containerInstance iceTrack.device
                    containerInstance iceTrack.monitoring
                    containerInstance iceTrack.serviceRequest
                    containerInstance iceTrack.notifications
                    containerInstance iceTrack.reporting
                    containerInstance iceTrack.administration
                    containerInstance iceTrack.eventBus
                }
                deploymentNode "Postgres service" "Private network, persistent postgres-volume." "PostgreSQL 18" "PostgreSQL" {
                    containerInstance iceTrack.platformDb
                }
            }
            deploymentNode "Vercel" "Static hosting with CDN." "Vercel" "Vercel" {
                deploymentNode "Web build" "" "Angular production build" {
                    containerInstance iceTrack.webApp
                }
            }
            deploymentNode "GitHub Pages" "Static hosting." "GitHub Pages" "GitHub" {
                containerInstance iceTrack.landingPage
            }
            deploymentNode "Technician phone" "Installed from Firebase App Distribution (release signing)." "Android" "Android" {
                containerInstance iceTrack.mobileApp
                containerInstance iceTrack.mobileStorage
            }
            deploymentNode "Customer site" "Ice cream parlor, store or restaurant." "Local network" {
                deploymentNode "Edge gateway" "Laptop, mini-PC or Raspberry Pi on the site network." "Docker, Python 3.13" "Docker" {
                    containerInstance iceTrack.edgeApi
                    containerInstance iceTrack.edgeDb
                }
                deploymentNode "ESP32 device" "One per refrigeration unit (Wokwi simulation during development, reaching the edge through a Cloudflare tunnel)." "ESP32" "ESP32" {
                    containerInstance iceTrack.embeddedApp
                }
            }
        }
    }

    views {
        systemLandscape "SystemLandscape" {
            include *
            autoLayout
        }
        systemContext iceTrack "SystemContext" {
            include *
            autoLayout
        }
        container iceTrack "ContainerView" {
            include *
            exclude "element.tag==Module -> element.tag==Module"
            autoLayout lr 500 200
        }
        container iceTrack "PlatformApiModules" "Bounded context modules of the Platform API: context facade calls, integration events and the shared database." {
            include element.tag==Module
            include iceTrack.eventBus iceTrack.platformDb
            autoLayout lr
        }
        component iceTrack.embeddedApp "EmbeddedAppComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.edgeApi "EdgeApiComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.webApp "WebAppComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.mobileApp "MobileAppComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.iam "IamComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.profiles "ProfilesComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.assets "AssetsComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.device "DeviceManagementComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.monitoring "MonitoringComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.serviceRequest "ServiceRequestComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.notifications "NotificationsComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.reporting "ReportingComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        component iceTrack.administration "AdministrationComponents" {
            include *
            exclude "element.type==Container -> element.type==Container"
            exclude "element.type==Person -> element.type==Container"
            autoLayout
        }
        deployment iceTrack "Production" "ProductionDeployment" {
            include *
            autoLayout
        }

        styles {
            element "Element" {
                color #ffffff
                stroke #0b4f4c
                strokeWidth 2
                shape RoundedBox
                fontSize 22
            }
            element "Person" {
                shape Person
                background #1d4a5c
                stroke #12313d
            }
            element "Visitor" {
                background #7b8a8b
                stroke #5d6a6b
            }
            element "Software System" {
                background #127a77
                stroke #0b4f4c
            }
            element "External" {
                background #eef3d3
                stroke #b9c48d
                color #1d2b2b
            }
            element "Hardware" {
                background #d9d9d9
                stroke #a6a6a6
                color #1d2b2b
            }
            element "Container" {
                background #1f8f8a
                stroke #0b4f4c
            }
            element "Module" {
                shape RoundedBox
                width 520
                height 340
            }
            element "CoreContext" {
                background #0f6b67
            }
            element "SupportingContext" {
                background #2a9d8f
            }
            element "GenericContext" {
                background #5b8a96
            }
            element "Database" {
                shape Cylinder
                background #2f5f6b
                stroke #1d3f47
            }
            element "MessageBroker" {
                shape Pipe
                background #3f7f86
            }
            element "MobileApp" {
                shape MobileDevicePortrait
            }
            element "Browser" {
                shape WebBrowser
            }
            element "StaticContent" {
                shape Folder
            }
            element "Component" {
                color #1d2b2b
                stroke #7a9a9a
            }
            element "Interface" {
                background #fff2cc
            }
            element "Application" {
                background #cfe2f3
            }
            element "DomainAggregate" {
                background #d9ead3
            }
            element "DomainService" {
                background #d0e0e3
            }
            element "Infrastructure" {
                background #f4cccc
            }
            element "ACL" {
                shape Component
                background #f3f3f3
                stroke #b0b0b0
            }
            element "Deployment Node" {
                background #ffffff
                color #1d2b2b
                stroke #7a9a9a
            }
            element "Angular" {
                icon icons/angular.svg
            }
            element "Flutter" {
                icon icons/flutter.svg
            }
            element "Spring" {
                icon icons/spring.svg
            }
            element "PostgreSQL" {
                icon icons/postgresql.svg
            }
            element "SQLite" {
                icon icons/sqlite.svg
            }
            element "Flask" {
                icon icons/flask.svg
            }
            element "ESP32" {
                icon icons/espressif.svg
            }
            element "HTML" {
                icon icons/html5.svg
            }
            element "Android" {
                icon icons/android.svg
            }
            element "Google" {
                icon icons/google.svg
            }
            element "GoogleMaps" {
                icon icons/googlemaps.svg
            }
            element "GoogleCloud" {
                icon icons/googlecloud.svg
            }
            element "Firebase" {
                icon icons/firebase.svg
            }
            element "Railway" {
                icon icons/railway.svg
            }
            element "Vercel" {
                icon icons/vercel.svg
            }
            element "GitHub" {
                icon icons/github.svg
            }
            element "Docker" {
                icon icons/docker.svg
            }
            relationship "Relationship" {
                color #5f6b6b
                thickness 2
                fontSize 20
                dashed true
            }
        }
    }
}
