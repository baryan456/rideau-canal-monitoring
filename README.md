# Real-time Monitoring System for the Rideau Canal Skateway

* **Aryan Banoth**
* **Student ID 041293006** 
*  **CST8916, Fall 2026**

## Scenario overview

Ice conditions can vary along the Rideau Canal, so I wanted the dashboard to show each location on its own. I built a monitoring prototype for the National Capital Commission scenario that follows Dow’s Lake, Fifth Avenue, and the National Arts Centre (NAC). My goal was to see whether I could send readings continuously, turn them into summaries the dashboard could display, and keep a copy for later analysis. The sensor readings and safety labels come from a simulation.

## Repository links

| Repository | Contents |
|---|---|
| [Project documentation](https://github.com/baryan456/rideau-canal-monitoring) | Architecture, project evidence, and Stream Analytics query |
| [Sensor simulation](https://github.com/baryan456/rideau-canal-sensor-simulation) | Python simulator and setup instructions |
| [Web dashboard](https://github.com/baryan456/rideau-canal-dashboard) | Express API, browser dashboard, and deployment instructions |

[Open the live dashboard on Azure App Service](https://rideau-canal-dashboard-aryan.azurewebsites.net/) · [Repository and video links](LINKS.md)

## System architecture

![Simulated devices send telemetry to IoT Hub and Stream Analytics. The results go to Cosmos DB for the App Service dashboard and to Blob Storage for archiving.](architecture/architecture-diagram.png)

I used a Python simulator to send readings to Azure IoT Hub. Each device sends ice thickness, snow accumulation, surface temperature, and external temperature as timestamped JSON every 10 seconds. Stream Analytics groups those events into five-minute windows for each location and sends each summary to two places. Cosmos DB supplies the latest readings and chart data for the dashboard, and Blob Storage keeps a historical archive.

## Implementation overview

The [sensor simulator](https://github.com/baryan456/rideau-canal-sensor-simulation) connects to IoT Hub with a separate registered identity for each location. The [web dashboard](https://github.com/baryan456/rideau-canal-dashboard) uses an Express API on Azure App Service to read the aggregates from Cosmos DB.

| Component | Configuration |
|---|---|
| IoT Hub | `iot-rideau-canal-aryan` in Canada Central. Registered devices: `dows-lake`, `fifth-avenue`, and `nac`. |
| Stream Analytics | `asa-rideau-canal-aryan` in Canada Central. Input alias: `iot-rideau-canal-aryan`. Output aliases: `cosmos-output` and `blob-output`. See [query.sql](stream-analytics/query.sql). |
| Cosmos DB | `cosmos-rideau-canal-aryan-ce` in Canada East. Database `RideauCanalDB`, container `SensorAggregations`, partition key `/location`, and document ID `{location}-{timestamp}`. |
| Blob Storage | Storage account `strideaucanalaryan` in Canada Central. Private container `historical-data` stores line-separated JSON under `aggregations/{date}/{time}`. |
| Dashboard and hosting | Node.js 24 LTS, Express, the Azure Cosmos DB SDK, and Chart.js. Azure App Service runs on a Free F1 Linux plan in Canada East. |

In the [Stream Analytics query](stream-analytics/query.sql), I grouped events by their timestamps and locations. For each window, I calculated average, minimum, and maximum ice thickness and surface temperature, maximum snow accumulation, average external temperature, and the total reading count. The query uses the window end in the document ID and checks these conditions in order using the average ice thickness and surface temperature.

| Status | Ice thickness | Surface temperature |
|---|---:|---:|
| Safe | At least 30 cm | At most −2 °C |
| Caution | At least 25 cm | At most 0 °C, after checking Safe |
| Unsafe | All remaining combinations | |

The dashboard shows three location cards, an overall reporting status, and last-hour charts for average ice thickness and average surface temperature. The API exposes `GET /api/readings/latest` and `GET /api/readings/history`.

## Setup instructions

**Prerequisites.** An Azure subscription, Azure CLI with the `azure-iot` extension, Python 3.11, Node.js 24 LTS with npm, and Git.

1. Clone the three repositories linked above.
2. Create an IoT Hub and register the three devices. Follow the [simulator setup](https://github.com/baryan456/rideau-canal-sensor-simulation) to load the device connection strings and run the simulator.
3. Create the Cosmos DB database and container, and create the private Blob Storage container listed above.
4. Create the Stream Analytics job, configure the IoT Hub input and the two outputs, and save the [SQL query](stream-analytics/query.sql). Start the job and check that both storage outputs receive records.
5. Follow the [dashboard setup and deployment guide](https://github.com/baryan456/rideau-canal-dashboard) to run the dashboard locally and deploy it to App Service. Set `COSMOS_ENDPOINT` and `COSMOS_KEY` in the local environment or App Service settings. Use a read-only Cosmos DB key and keep credentials out of Git.
6. For the integration test, run the simulator for at least 30 minutes. Check that both storage outputs receive records and that both trend charts show all three locations.

## Results and analysis

When I opened the deployed dashboard, all three locations were reporting. I used the five-minute window ending at **9:30 a.m. Ottawa time on December 12, 2026** as a spot check. Each location had 30 readings, which matched the expected count for one reading every 10 seconds.

| Location | Average ice thickness | Average surface temperature | Simulated status |
|---|---:|---:|---|
| Dow’s Lake | 34.0 cm | −4.0 °C | Safe |
| Fifth Avenue | 26.8 cm | −1.0 °C | Caution |
| NAC | 22.0 cm | 1.0 °C | Unsafe |

The three locations gave me a way to check all three branches of the safety rule. Dow’s Lake met both Safe thresholds. Fifth Avenue was cold enough for Caution, but its average ice thickness was below 30 cm. NAC had the thinnest ice and the warmest surface in this sample. I also saw that the dashboard could fetch data every 30 seconds while the cards kept showing the same window until Stream Analytics produced the next one.

### Screenshots

| Evidence | What it shows |
|---|---|
| [01 · IoT Hub devices](screenshots/01-iot-hub-devices.png) | The three registered devices. |
| [02 · IoT Hub metrics](screenshots/02-iot-hub-metrics.png) | Incoming telemetry in Azure Monitor. |
| [03 · Stream Analytics query](screenshots/03-stream-analytics-query.png) | The query editor and test results. |
| [04 · Stream Analytics running](screenshots/04-stream-analytics-running.png) | The job in the Running state. |
| [05 · Cosmos DB data](screenshots/05-cosmos-db-data.png) | Stored aggregates in Data Explorer. |
| [06 · Blob Storage files](screenshots/06-blob-storage-files.png) | Archived JSON in the historical-data container. |
| [07 · Local dashboard](screenshots/07-dashboard-local.png) | The location cards and both charts running locally. |
| [08 · Azure dashboard](screenshots/08-dashboard-azure.png) | The deployed dashboard, charts, and Azure URL. |

## Challenges and solutions

- **Cosmos DB capacity.** My first attempt to create the account in Canada Central failed because Azure reported high demand. I used Canada East for the free-tier account and verified that Stream Analytics was writing documents to it.
- **App Service quota.** Canada Central reported an F1 quota of zero for my deployment. I tried Canada East and checked the plan details to confirm it was on the Free tier.
- **ZIP deployment.** The first upload failed with an HTTP 400. The detailed Oryx log showed that npm had installed the dependencies, but the file copy failed on paths like `public\app.js`. I rebuilt the ZIP with forward-slash paths and confirmed that the deployed dashboard loaded fresh data and both charts. I learned to check the detailed build log before changing the app code or runtime.

## Video demonstration

<!-- Replace this line with the unlisted YouTube link before submission. -->
**Demo video** · Unlisted YouTube link pending.

## AI tools used

- **Tool** · ChatGPT
- **Purpose** · Code and documentation drafting, deployment troubleshooting, and architecture diagram creation.
- **Extent** · I used ChatGPT to draft the simulator, SQL query, dashboard code, README, and architecture diagram. It also helped me interpret Azure errors. I ran the commands, configured the Azure services, tested the outputs and dashboard, and took the screenshots.

## References

- [Microsoft Learn · Azure IoT Hub](https://learn.microsoft.com/en-us/azure/iot-hub/)
- [Microsoft Learn · Azure Stream Analytics](https://learn.microsoft.com/en-us/azure/stream-analytics/)
- [Microsoft Learn · Azure Cosmos DB](https://learn.microsoft.com/en-us/azure/cosmos-db/)
- [Microsoft Learn · Azure Blob Storage](https://learn.microsoft.com/en-us/azure/storage/blobs/)
- [Microsoft Learn · App Service for Node.js](https://learn.microsoft.com/en-us/azure/app-service/configure-language-nodejs)
- [Express](https://expressjs.com/) and [Chart.js](https://www.chartjs.org/)
