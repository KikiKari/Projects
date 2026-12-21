// abstraction-provenance: {"artifact_sha256": "820f2b1eac71bfa6c59ec2c4217450d8a98100993d82d3f3317ecb0ce183ffea", "source_sha256": "296d7bf0d3cace886989f316ec627d932e5f8a2dff0be67e37a7b700ce6a1637", "target_language": "java"}
// websearch-monitor.sh — portiert nach java
// Quelle: shell, OpenClaw@gateway1:scripts/websearch-monitor.sh
// auch in: OpenClaw@gateway2:scripts/websearch-monitor.sh
// Erzeugt: 2026-12-21 durch ABSTRACTIONS_MANAGER.py

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Arrays;
import java.util.List;

public class WebsearchMonitor {
    public static void main(String[] args) throws InterruptedException {
        String topic = args.length == 0 || args[0].isEmpty()
                ? "Linux kernel security updates"
                : args[0];

        System.out.println("Prüfe: " + topic);

        if (commandExists("tvly")) {
            List<String> searchCommand = Arrays.asList(
                    "tvly", "search", topic,
                    "--topic", "news",
                    "--time-range", "week",
                    "--max-results", "5",
                    "--include-answer", "advanced");
            List<String> jqCommand = Arrays.asList(
                    "jq", "-r", ".answer // \"Keine Zusammenfassung verfügbar\"");
            runPipeline(searchCommand, jqCommand, true, false);
        } else {
            String query = topic.replace(" ", "+");
            List<String> searchCommand = Arrays.asList(
                    "curl", "-s", "http://localhost:8888/search?q=" + query + "&format=json");
            List<String> jqCommand = Arrays.asList(
                    "jq", "-r", ".results[:3] | .[] | \"\\(.title)\\n\\(.url)\"");
            int jqStatus = runPipeline(searchCommand, jqCommand, true, true);
            if (jqStatus != 0) {
                System.out.println("SearXNG nicht verfügbar");
            }
        }
    }

    private static boolean commandExists(String command) {
        String path = System.getenv("PATH");
        if (path == null) {
            return false;
        }

        for (String directory : path.split(java.io.File.pathSeparator, -1)) {
            Path candidate = Paths.get(directory.isEmpty() ? "." : directory, command);
            if (Files.isRegularFile(candidate) && Files.isExecutable(candidate)) {
                return true;
            }
        }
        return false;
    }

    private static int runPipeline(
            List<String> producerCommand,
            List<String> consumerCommand,
            boolean discardProducerError,
            boolean returnConsumerStatus) throws InterruptedException {
        Process producer = null;

        try {
            ProcessBuilder producerBuilder = new ProcessBuilder(producerCommand);
            if (discardProducerError) {
                producerBuilder.redirectError(ProcessBuilder.Redirect.DISCARD);
            }
            producer = producerBuilder.start();

            ProcessBuilder consumerBuilder = new ProcessBuilder(consumerCommand);
            consumerBuilder.redirectOutput(ProcessBuilder.Redirect.INHERIT);
            consumerBuilder.redirectError(ProcessBuilder.Redirect.INHERIT);
            Process consumer = consumerBuilder.start();

            Process finalProducer = producer;
            Thread pipeThread = new Thread(() -> {
                try (InputStream input = finalProducer.getInputStream();
                     OutputStream output = consumer.getOutputStream()) {
                    input.transferTo(output);
                } catch (IOException ignored) {
                    // Das Ende einer Pipeline kann den Schreibvorgang vorzeitig beenden.
                }
            });
            pipeThread.start();

            int consumerStatus = consumer.waitFor();
            int producerStatus = producer.waitFor();
            pipeThread.join();

            return returnConsumerStatus ? consumerStatus : producerStatus;
        } catch (IOException e) {
            if (producer != null) {
                producer.destroyForcibly();
            }
            if (returnConsumerStatus) {
                return 127;
            }
            System.err.println("jq: command not found");
            return 127;
        }
    }
}
