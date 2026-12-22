import java.net.*;
public class NetworkProbe {
  public static void main(String[] args) throws Exception {
    System.out.println(InetAddress.getByName("repo.maven.apache.org"));
    var connection = (HttpURLConnection)new URL("https://repo.maven.apache.org/maven2/").openConnection();
    connection.setConnectTimeout(10000);
    connection.setReadTimeout(10000);
    connection.setRequestMethod("HEAD");
    System.out.println(connection.getResponseCode());
  }
}
